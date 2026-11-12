import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/error/error.dart';
import 'package:build/build.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_web_bridge_generator/src/bridge_generator.dart';
import 'package:source_gen/source_gen.dart';
import 'package:test/test.dart';

const _imports = '''
import 'dart:async';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
''';

// Generation uses resolved elements and annotation values, not build assets.
class _UnusedBuildStep implements BuildStep {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected build asset access: $invocation');
}

Future<String> _generate(
  String source, {
  Map<String, String> files = const {},
  bool compile = false,
  bool validateApi = false,
}) async {
  final directory = Directory(
    'test',
  ).createTempSync('bridge_fixture_').absolute;
  AnalysisContextCollection? contexts;
  try {
    final main = File.fromUri(directory.uri.resolve('main.dart'));
    main.writeAsStringSync(source);
    for (final entry in files.entries) {
      File('${directory.path}/${entry.key}').writeAsStringSync(entry.value);
    }
    contexts = AnalysisContextCollection(includedPaths: [directory.path]);
    final result =
        await contexts
                .contextFor(main.path)
                .currentSession
                .getResolvedUnit(main.path)
            as ResolvedUnitResult;
    final reader = LibraryReader(result.libraryElement);
    final checker = validateApi
        ? const TypeChecker.typeNamed(
            BridgeApi,
            inPackage: 'interpreter_web_bridge',
          )
        : const TypeChecker.typeNamed(
            BridgeModule,
            inPackage: 'interpreter_web_bridge',
          );
    final annotated = reader.annotatedWith(checker).single;
    final GeneratorForAnnotation generator = validateApi
        ? BridgeApiValidator()
        : BridgeModuleGenerator();
    final output =
        generator.generateForAnnotatedElement(
              annotated.element,
              annotated.annotation,
              _UnusedBuildStep(),
            )
            as String;
    if (compile) {
      File(
        '${directory.path}/main.g.dart',
      ).writeAsStringSync("part of 'main.dart';\n$output");
      await contexts.dispose();
      contexts = AnalysisContextCollection(includedPaths: [directory.path]);
      final resolved =
          await contexts
                  .contextFor(main.path)
                  .currentSession
                  .getResolvedLibrary(main.path)
              as ResolvedLibraryResult;
      final errors = resolved.units
          .expand((unit) => unit.diagnostics)
          .where(
            (error) =>
                error.diagnosticCode.severity == DiagnosticSeverity.ERROR,
          );
      expect(errors, isEmpty, reason: errors.join('\n'));
    }
    return output;
  } finally {
    await contexts?.dispose();
    directory.deleteSync(recursive: true);
  }
}

String _module(String api, {String apis = 'Api'}) =>
    '''
$_imports
$api
@BridgeModule(apis: [$apis])
class Module {}
''';

void main() {
  test(
    'merged endpoints compile with sync/async, payload, and void results',
    () async {
      final output = await _generate('''
$_imports
part 'main.g.dart';
@BridgeApi(handlers: ['main', 'window'])
class WindowApi {
  @BridgeMethod('state')
  Map<String, Object?> state() => {};
  @BridgeMethod('open')
  Future<Object?> open(Object? data) async => data;
  @BridgeMethod('syncVoid')
  void syncVoid() {}
  @BridgeMethod('asyncVoid')
  Future<void> asyncVoid(Object? data) async {}
  @BridgeMethod('futureOrVoid')
  FutureOr<void> futureOrVoid() {}
  Object? hidden(Object? data) => data;
}
@BridgeApi(handlers: ['main', 'log'])
class LogApi {
  @BridgeMethod('write')
  void write(Object? data) {}
}
@BridgeModule(apis: [WindowApi, LogApi])
class Module {}
''', compile: true);
      expect(
        output,
        contains('class ModuleBindings extends BridgeModuleBindings'),
      );
      expect(RegExp('case "main":').allMatches(output), hasLength(1));
      expect(
        RegExp(r'dispatcher.register\("state"').allMatches(output),
        hasLength(2),
      );
      expect(output, isNot(contains('.hidden(')));
    },
  );

  test('imported APIs and prefixed runtime imports compile', () async {
    final output = await _generate(
      '''
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart' as bridge;
import 'api.dart' as remote;
part 'main.g.dart';
@bridge.BridgeModule(apis: [remote.RemoteApi])
class Module {}
''',
      files: {
        'api.dart':
            '''
$_imports
@BridgeApi(handlers: ['remote'])
class RemoteApi {
  @BridgeMethod('echo')
  Object? echo(Object? data) => data;
}
''',
      },
      compile: true,
    );
    expect(output, contains('extends bridge.BridgeModuleBindings'));
    expect(output, contains('final remote.RemoteApi remoteApi;'));
  });

  test(
    'keys are safe Dart literals including interpolation and newlines',
    () async {
      await _generate(
        _module(r'''
part 'main.g.dart';
@BridgeApi(handlers: ['main'])
class Api {
  @BridgeMethod(r'quote" slash\\ dollar$variable' '\n中文')
  Object? invoke(Object? data) => data;
}
'''),
        compile: true,
      );
    },
  );

  final invalidApis = <String, (String, String)>{
    'empty handlers': (
      "@BridgeApi(handlers: []) class Api { @BridgeMethod('a') void a() {} }",
      'nonempty and unique',
    ),
    'duplicate handlers': (
      "@BridgeApi(handlers: ['a', 'a']) class Api { @BridgeMethod('a') void a() {} }",
      'nonempty and unique',
    ),
    'invalid name': (
      "@BridgeApi(handlers: ['bad name']) class Api { @BridgeMethod('a') void a() {} }",
      'Invalid JavaScript handler name',
    ),
    'empty key': (
      "@BridgeApi(handlers: ['a']) class Api { @BridgeMethod(' ') void a() {} }",
      'nonempty and unique',
    ),
    'duplicate key': (
      "@BridgeApi(handlers: ['a']) class Api { @BridgeMethod('x') void a() {} @BridgeMethod('x') void b() {} }",
      'nonempty and unique',
    ),
    'no methods': (
      "@BridgeApi(handlers: ['a']) class Api {}",
      'must declare a BridgeMethod',
    ),
    'static': (
      "@BridgeApi(handlers: ['a']) class Api { @BridgeMethod('x') static void a() {} }",
      'instance method',
    ),
    'private': (
      "@BridgeApi(handlers: ['a']) class Api { @BridgeMethod('x') void _a() {} }",
      'public',
    ),
    'generic method': (
      "@BridgeApi(handlers: ['a']) class Api { @BridgeMethod('x') void a<T>() {} }",
      'non-generic',
    ),
    'generic class': (
      "@BridgeApi(handlers: ['a']) class Api<T> { @BridgeMethod('x') void a() {} }",
      'non-generic',
    ),
    'abstract method': (
      "@BridgeApi(handlers: ['a']) abstract class Api { @BridgeMethod('x') void a(); }",
      'concrete',
    ),
    'typed payload': (
      "@BridgeApi(handlers: ['a']) class Api { @BridgeMethod('x') void a(bool value) {} }",
      'positional Object?',
    ),
    'nonnull payload': (
      "@BridgeApi(handlers: ['a']) class Api { @BridgeMethod('x') void a(Object value) {} }",
      'positional Object?',
    ),
    'named payload': (
      "@BridgeApi(handlers: ['a']) class Api { @BridgeMethod('x') void a({Object? value}) {} }",
      'positional Object?',
    ),
    'multiple payloads': (
      "@BridgeApi(handlers: ['a']) class Api { @BridgeMethod('x') void a(Object? a, Object? b) {} }",
      'zero arguments',
    ),
    'annotated getter': (
      "@BridgeApi(handlers: ['a']) class Api { @BridgeMethod('x') Object? get x => null; }",
      'only annotate methods',
    ),
    'inherited annotation': (
      "class Parent { @BridgeMethod('x') void a() {} } @BridgeApi(handlers: ['a']) class Api extends Parent {}",
      'Inherited',
    ),
  };
  for (final entry in invalidApis.entries) {
    test(
      'API validator rejects ${entry.key} before module composition',
      () async {
        await expectLater(
          _generate('$_imports\n${entry.value.$1}', validateApi: true),
          throwsA(
            isA<InvalidGenerationSourceError>().having(
              (error) => error.message,
              'message',
              contains(entry.value.$2),
            ),
          ),
        );
      },
    );
  }

  test('module rejects conflicting keys across API classes', () async {
    await expectLater(
      _generate(
        _module('''
@BridgeApi(handlers: ['main'])
class Api { @BridgeMethod('x') void a() {} }
@BridgeApi(handlers: ['main'])
class Other { @BridgeMethod('x') void b() {} }
''', apis: 'Api, Other'),
      ),
      throwsA(
        isA<InvalidGenerationSourceError>().having(
          (error) => error.message,
          'message',
          contains('Duplicate bridge key x in handler main'),
        ),
      ),
    );
  });

  test('same key in isolated handlers compiles', () async {
    await _generate(
      _module('''
part 'main.g.dart';
@BridgeApi(handlers: ['one'])
class Api { @BridgeMethod('x') void a() {} }
@BridgeApi(handlers: ['two'])
class Other { @BridgeMethod('x') void b() {} }
''', apis: 'Api, Other'),
      compile: true,
    );
  });

  test(
    'API names cannot collide with keywords, bindings, or local variables',
    () async {
      final output = await _generate(
        _module('''
part 'main.g.dart';
@BridgeApi(handlers: ['one'])
class Class { @BridgeMethod('a') void call() {} }
@BridgeApi(handlers: ['one'])
class HandlerNames { @BridgeMethod('b') void call() {} }
@BridgeApi(handlers: ['one'])
class Dispatcher { @BridgeMethod('c') void call() {} }
''', apis: 'Class, HandlerNames, Dispatcher'),
        compile: true,
      );
      expect(output, contains('final Class classApi;'));
      expect(output, contains('final HandlerNames handlerNamesApi;'));
      expect(output, contains('this.dispatcher.call()'));
    },
  );

  for (final apis in ['', 'Api, Api', 'String']) {
    test('module rejects invalid API list [$apis]', () async {
      await expectLater(
        _generate(
          _module('''
@BridgeApi(handlers: ['main'])
class Api { @BridgeMethod('x') void a() {} }
''', apis: apis),
        ),
        throwsA(isA<InvalidGenerationSourceError>()),
      );
    });
  }
}
