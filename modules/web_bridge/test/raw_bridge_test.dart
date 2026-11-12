import 'dart:convert';

import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:test/test.dart';

void main() {
  test(
    'raw plugin calls preserve argument count, JSON types and return values',
    () async {
      final registry = BridgeRegistry();
      addTearDown(registry.dispose);
      registry.registerRawCallback('example/raw', (args) async => args);
      for (final args in <List<Object?>>[
        [],
        [null],
        ['{"text":"keep as string"}'],
        [
          {
            'text': "中文 '\n",
            'nested': [true, null],
          },
          'example.txt',
          1,
        ],
      ]) {
        expect(
          await registry.dispatchJavaScriptHandler('example/raw', args),
          args,
        );
      }
      registry.registerRawCallback('empty', (_) => null);
      expect(await registry.dispatchJavaScriptHandler('empty', []), isNull);
      registry.registerCallback('structured', (data) => data);
      expect(
        await registry.dispatchJavaScriptHandler('structured', [
          {'key': 'invoke', 'data': 'structured result'},
        ]),
        {'ok': true, 'result': 'structured result'},
      );
      expect(
        (await registry.dispatchJavaScriptHandler('structured', [1, 2])
            as Map)['ok'],
        false,
      );
    },
  );

  test(
    'raw callbacks share name validation, registration and lifecycle',
    () async {
      final registry = BridgeRegistry();
      final changes = <String>[];
      final subscription = registry.changes.listen(
        (event) => changes.add('${event.name}:${event.added}'),
      );
      addTearDown(subscription.cancel);
      registry.registerRawCallback('raw', (_) => true);
      expect(registry.contains('raw'), true);
      expect(registry.names, ['raw']);
      expect(
        () => registry.registerCallback('raw', (_) => null),
        throwsStateError,
      );
      expect(
        () => registry.registerRawCallback('raw', (_) => null),
        throwsStateError,
      );
      registry.registerCallback('structured', (_) => null);
      expect(
        () => registry.registerRawCallback('structured', (_) => null),
        throwsStateError,
      );
      expect(
        () => registry.registerRawCallback('bad name', (_) => null),
        throwsArgumentError,
      );
      void validator(String name) {
        if (name == 'reserved') throw ArgumentError('reserved');
      }

      registry.addNameValidator(validator);
      expect(
        () => registry.registerRawCallback('reserved', (_) => null),
        throwsArgumentError,
      );
      expect(registry.unregister('raw'), true);
      expect(registry.contains('raw'), false);
      registry.registerRawCallback('raw', (_) => null);
      registry.dispose();
      expect(changes, [
        'raw:true',
        'structured:true',
        'raw:false',
        'raw:true',
        'structured:false',
        'raw:false',
      ]);
      await expectLater(
        registry.dispatchJavaScriptHandler('raw', []),
        throwsStateError,
      );
      expect(
        () => registry.registerRawCallback('late', (_) => null),
        throwsStateError,
      );
    },
  );

  test(
    'raw callback failures propagate and non-JSON values are rejected',
    () async {
      final registry = BridgeRegistry();
      addTearDown(registry.dispose);
      registry.registerRawCallback(
        'fails',
        (_) => throw StateError('expected'),
      );
      await expectLater(
        registry.dispatchJavaScriptHandler('fails', []),
        throwsStateError,
      );
      registry.registerRawCallback('echo', (args) => args);
      await expectLater(
        registry.dispatchJavaScriptHandler('echo', [Object()]),
        throwsA(isA<JsonUnsupportedObjectError>()),
      );
      registry.registerRawCallback('invalid', (_) => Object());
      await expectLater(
        registry.dispatchJavaScriptHandler('invalid', []),
        throwsA(isA<JsonUnsupportedObjectError>()),
      );
    },
  );
}
