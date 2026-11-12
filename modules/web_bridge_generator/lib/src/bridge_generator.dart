import 'dart:convert';

import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:build/build.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:source_gen/source_gen.dart';

const _apiChecker = TypeChecker.typeNamed(
  BridgeApi,
  inPackage: 'interpreter_web_bridge',
);
const _methodChecker = TypeChecker.typeNamed(
  BridgeMethod,
  inPackage: 'interpreter_web_bridge',
);

Never _fail(String message, Element element) =>
    throw InvalidGenerationSourceError(message, element: element);

// JSON quoting also escapes newlines, quotes and backslashes. Escape Dart's
// interpolation marker separately so arbitrary method keys remain literals.
String _literal(String value) => jsonEncode(value).replaceAll(r'$', r'\$');

class _Method {
  _Method(this.element, this.key);
  final MethodElement element;
  final String key;

  String binding(String receiver) {
    final argument = element.formalParameters.isEmpty ? '' : 'data';
    final call = 'this.$receiver.${element.name}($argument)';
    final result = element.returnType;
    if (result is VoidType) return '(data) { $call; return null; }';
    if ((result.isDartAsyncFuture || result.isDartAsyncFutureOr) &&
        result is ParameterizedType &&
        result.typeArguments.single is VoidType) {
      return '(data) async { await $call; return null; }';
    }
    return '(data) => $call';
  }
}

class _Api {
  _Api(this.element, this.handlers, this.methods);
  final ClassElement element;
  final List<String> handlers;
  final List<_Method> methods;
}

_Api _readApi(Element element) {
  if (element is! ClassElement || element.typeParameters.isNotEmpty) {
    _fail('BridgeApi requires a non-generic class.', element);
  }
  final annotation = _apiChecker.firstAnnotationOfExact(element);
  if (annotation == null) _fail('Module API must have @BridgeApi.', element);
  final handlers = ConstantReader(
    annotation,
  ).read('handlers').listValue.map((value) => value.toStringValue()!).toList();
  if (handlers.isEmpty || handlers.toSet().length != handlers.length) {
    _fail('BridgeApi handlers must be nonempty and unique.', element);
  }
  for (final name in handlers) {
    if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9_.-]{0,63}$').hasMatch(name)) {
      _fail('Invalid JavaScript handler name: $name.', element);
    }
  }
  // Inherited annotations must never be silently omitted. Keep the explicit
  // declaration boundary until inheritance/override routing is specified.
  for (final parent in element.allSupertypes) {
    if (parent.element.methods.any(_methodChecker.hasAnnotationOfExact)) {
      _fail(
        'Inherited BridgeMethod annotations are unsupported; declare the '
        'annotated methods directly on the API class.',
        element,
      );
    }
  }
  final methods = <_Method>[];
  final keys = <String>{};
  for (final method in element.methods) {
    final metadata = _methodChecker.firstAnnotationOfExact(method);
    if (metadata == null) continue;
    final key = ConstantReader(metadata).read('key').stringValue;
    if (key.trim().isEmpty || !keys.add(key)) {
      _fail('Bridge method keys must be nonempty and unique: $key.', method);
    }
    if (method.isStatic ||
        method.isPrivate ||
        method.isAbstract ||
        method.typeParameters.isNotEmpty ||
        method.formalParameters.length > 1) {
      _fail(
        'BridgeMethod requires a public, concrete, non-generic instance '
        'method with zero arguments or one positional Object? argument.',
        method,
      );
    }
    if (method.formalParameters.isNotEmpty) {
      final parameter = method.formalParameters.single;
      if (!parameter.isPositional ||
          !parameter.type.isDartCoreObject ||
          parameter.type.nullabilitySuffix != NullabilitySuffix.question) {
        _fail(
          'BridgeMethod parameter must be positional Object?; decode and '
          'validate data inside the method.',
          method,
        );
      }
    }
    methods.add(_Method(method, key));
  }
  for (final member in [
    ...element.fields,
    ...element.getters,
    ...element.setters,
  ]) {
    if (_methodChecker.hasAnnotationOfExact(member)) {
      _fail('BridgeMethod can only annotate methods.', member);
    }
  }
  if (methods.isEmpty) _fail('BridgeApi must declare a BridgeMethod.', element);
  return _Api(element, handlers, methods);
}

/// Validate API declarations even when they have not been added to a module.
class BridgeApiValidator extends GeneratorForAnnotation<BridgeApi> {
  BridgeApiValidator() : super(inPackage: 'interpreter_web_bridge');

  @override
  String generateForAnnotatedElement(
    Element element,
    ConstantReader annotation,
    BuildStep buildStep,
  ) {
    _readApi(element);
    return '';
  }
}

/// Emits direct calls in the module library, including APIs from imported
/// libraries/packages. No scanning of unrelated packages or runtime reflection.
class BridgeModuleGenerator extends GeneratorForAnnotation<BridgeModule> {
  BridgeModuleGenerator() : super(inPackage: 'interpreter_web_bridge');

  @override
  String generateForAnnotatedElement(
    Element element,
    ConstantReader annotation,
    BuildStep buildStep,
  ) {
    if (element is! ClassElement || element.typeParameters.isNotEmpty) {
      _fail('BridgeModule requires a non-generic class.', element);
    }
    final values = annotation.read('apis').listValue;
    if (values.isEmpty) _fail('BridgeModule apis must not be empty.', element);
    final apis = <_Api>[];
    final seen = <Element>{};
    final names = <String>{};
    final typeNames = <String>[];
    final parameters = <String>[];
    for (final value in values) {
      final type = value.toTypeValue();
      if (type is! InterfaceType ||
          type.element is! ClassElement ||
          type.typeArguments.isNotEmpty) {
        _fail(
          'BridgeModule apis must contain non-generic API class types.',
          element,
        );
      }
      final api = _readApi(type.element);
      if (!seen.add(api.element)) _fail('Duplicate API in module.', element);
      final name = api.element.name!;
      var parameter = '${name[0].toLowerCase()}${name.substring(1)}';
      if (Keyword.keywords.containsKey(parameter) ||
          const {
            'handlerNames',
            'registerMethods',
            'createDispatcher',
            'registerInto',
            'hashCode',
            'runtimeType',
            'toString',
            'noSuchMethod',
          }.contains(parameter)) {
        parameter = '${parameter}Api';
      }
      if (!names.add(parameter)) {
        _fail(
          'API class names must be unique within a module: $name.',
          element,
        );
      }
      apis.add(api);
      typeNames.add(_reference(element, api.element));
      parameters.add(parameter);
    }
    final runtime = _runtimeReferences(element);
    final handlers = <String, List<(String, _Method)>>{};
    for (var i = 0; i < apis.length; i++) {
      for (final handler in apis[i].handlers) {
        final entries = handlers.putIfAbsent(handler, () => []);
        for (final method in apis[i].methods) {
          if (entries.any((entry) => entry.$2.key == method.key)) {
            _fail(
              'Duplicate bridge key ${method.key} in handler $handler.',
              method.element,
            );
          }
          entries.add((parameters[i], method));
        }
      }
    }
    final output = StringBuffer()
      ..writeln('class ${element.name}Bindings extends ${runtime.$1} {')
      ..writeln('const ${element.name}Bindings({');
    for (final parameter in parameters) {
      output.writeln('required this.$parameter,');
    }
    output.writeln('});');
    for (var i = 0; i < apis.length; i++) {
      output.writeln('final ${typeNames[i]} ${parameters[i]};');
    }
    output
      ..writeln('@override')
      ..writeln('List<String> get handlerNames => const [')
      ..writeln(handlers.keys.map(_literal).join(','))
      ..writeln('];')
      ..writeln('@override')
      ..writeln(
        'void registerMethods(String handlerName, ${runtime.$2} dispatcher) {',
      )
      ..writeln('switch (handlerName) {');
    for (final entry in handlers.entries) {
      output.writeln('case ${_literal(entry.key)}:');
      for (final (receiver, method) in entry.value) {
        output.writeln(
          'dispatcher.register(${_literal(method.key)}, '
          '${method.binding(receiver)});',
        );
      }
      output.writeln('return;');
    }
    output
      ..writeln(
        'default: throw ArgumentError.value(handlerName, '
        "'handlerName', 'Unknown handler');",
      )
      ..writeln('}}}');
    return output.toString();
  }
}

String _reference(ClassElement module, Element target) {
  final name = target.name!;
  for (final fragment in module.library.fragments) {
    if (fragment.scope.lookup(name).getter == target) return name;
    for (final prefix in fragment.prefixes) {
      if (prefix.scope.lookup(name).getter == target) {
        return '${prefix.name}.$name';
      }
    }
  }
  _fail(
    'Import ${target.name} into the module library so generated bindings '
    'can reference it.',
    module,
  );
}

(String, String) _runtimeReferences(ClassElement module) {
  // Resolve through the actual imports to support prefixes and show/hide.
  // Runtime types share the annotation package but must be in scope themselves.
  for (final fragment in module.library.fragments) {
    for (final import in fragment.libraryImports) {
      final exports = import.importedLibrary?.exportNamespace;
      final base = exports?.get2('BridgeModuleBindings');
      final dispatcher = exports?.get2('BridgeDispatcher');
      if (base != null &&
          dispatcher != null &&
          base.library?.uri.toString() ==
              'package:interpreter_web_bridge/src/bridge_module_bindings.dart') {
        return (_reference(module, base), _reference(module, dispatcher));
      }
    }
  }
  _fail(
    'Import package:interpreter_web_bridge/interpreter_web_bridge.dart '
    'in the module library.',
    module,
  );
}
