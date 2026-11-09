import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:test/test.dart';

void main() {
  test(
    'named handlers isolate duplicate methods and reject payload routing spoofing',
    () async {
      final registry = BridgeRegistry();
      registry.register(
        'one',
        BridgeDispatcher()..register('echo', (_) => 'one'),
      );
      registry.register(
        'two',
        BridgeDispatcher()..register('echo', (_) => 'two'),
      );
      final request = {
        'version': 1,
        'id': 'a',
        'method': 'echo',
        'params': null,
      };
      expect((await registry.dispatch('one', request))['result'], 'one');
      expect((await registry.dispatch('two', request))['result'], 'two');
      final mismatch = await registry.dispatch('one', {
        ...request,
        'handlerName': 'two',
      });
      expect((mismatch['error'] as Map)['code'], 'HANDLER_MISMATCH');
      expect(
        ((await registry.dispatch('missing', request))['error'] as Map)['code'],
        'HANDLER_NOT_FOUND',
      );
      registry.dispose();
    },
  );
  test(
    'live registration, callbacks, method removal and registry shutdown',
    () async {
      final registry = BridgeRegistry();
      final changes = <String>[];
      final subscription = registry.changes.listen(
        (event) => changes.add('${event.name}:${event.added}'),
      );
      registry.registerCallback('echo', (params) => params);
      final request = {'version': 1, 'id': 'a', 'method': 'invoke'};
      expect((await registry.dispatch('echo', request))['result'], null);
      expect(
        (await registry.dispatch('echo', {
          ...request,
          'params': {
            'nested': [null, 1],
          },
        }))['result'],
        {
          'nested': [null, 1],
        },
      );
      expect(
        () => registry.registerCallback('echo', (_) => null),
        throwsStateError,
      );
      expect(
        () => registry.registerCallback('bad name', (_) => null),
        throwsArgumentError,
      );
      expect(registry['echo']!.unregister('invoke'), true);
      expect(
        ((await registry.dispatch('echo', request))['error'] as Map)['code'],
        'METHOD_NOT_FOUND',
      );
      registry['echo']!.register('invoke', (_) => 'replacement');
      expect(
        (await registry.dispatch('echo', request))['result'],
        'replacement',
      );
      expect(registry.unregister('echo'), true);
      registry.registerCallback('echo', (_) => null);
      registry.dispose();
      registry.dispose();
      expect(changes, ['echo:true', 'echo:false', 'echo:true', 'echo:false']);
      expect(
        ((await registry.dispatch('echo', request))['error'] as Map)['code'],
        'BRIDGE_CLOSED',
      );
      expect(
        () => registry.registerCallback('late', (_) => null),
        throwsStateError,
      );
      await subscription.cancel();
    },
  );
  test(
    'transport validators enforce names both initially and during runtime',
    () {
      final registry = BridgeRegistry();
      void validator(String name) {
        if (name == 'reserved') throw ArgumentError('reserved');
      }

      registry.addNameValidator(validator);
      expect(
        () => registry.registerCallback('reserved', (_) => null),
        throwsArgumentError,
      );
      expect(registry.names, isEmpty);
      registry.removeNameValidator(validator);
      registry.registerCallback('reserved', (_) => null);
      expect(() => registry.addNameValidator(validator), throwsArgumentError);
      registry.dispose();
    },
  );
}
