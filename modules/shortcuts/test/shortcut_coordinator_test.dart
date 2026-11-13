import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_webview/interpreter_webview.dart';
import 'package:interpreter_shortcuts/interpreter_shortcuts.dart';

class _Backend implements ShortcutBackend {
  final callbacks = <Object, void Function()>{};
  bool fail = false;
  @override
  Future<void> reset() async => callbacks.clear();
  @override
  Future<Object> register(
    Map<String, Object?> binding,
    void Function() pressed,
  ) async {
    if (fail) throw StateError('occupied');
    final handle = Object();
    callbacks[handle] = pressed;
    return handle;
  }

  @override
  Future<void> unregister(Object handle) async => callbacks.remove(handle);
}

class _Store implements ShortcutStore {
  Map<String, Object?>? value;
  bool fail = false;
  @override
  Future<Map<String, Object?>?> read() async => value;
  @override
  Future<void> write(Map<String, Object?> candidate) async {
    if (fail) throw StateError('read only');
    value = Map<String, Object?>.from(jsonDecode(jsonEncode(candidate)) as Map);
  }

  @override
  Future<void> close() async {}
}

Map<String, Object?> _binding({
  String id = 'demo.interpretation',
  String code = 'F9',
}) => {
  'id': id,
  'label': 'demo',
  'scope': 'global',
  'lifetime': 'application',
  'target': 'business.main',
  'key': {
    'code': code,
    'modifiers': ['Shift', 'Control'],
  },
  'action': {'kind': 'web', 'id': 'web.toggleInterpretation', 'params': null},
  'enabled': true,
};
Matcher _fault(String code) =>
    isA<BridgeFault>().having((error) => error.code, 'code', code);

void main() {
  late _Backend backend;
  late _Store store;
  late ShortcutCoordinator service;
  var operation = 0;
  setUp(() async {
    backend = _Backend();
    store = _Store();
    service = ShortcutCoordinator(backend, store);
    await service.start();
  });
  tearDown(() async => service.close());
  Future<Object?> write(String key, Map<String, Object?> data) =>
      service.call(key, {
        'expectedRevision': service.snapshot()['revision'],
        'operationId': 'test-${operation++}',
        ...data,
      });

  test('normalized conflict includes disabled configuration; rejection has no side effects', () async {
    await write('shortcut.bind', {'binding': _binding()});
    await write('shortcut.setEnabled', {
      'id': 'demo.interpretation',
      'enabled': false,
    });
    expect(backend.callbacks, isEmpty);
    final revision = service.snapshot()['revision'];
    final result = await service.call('shortcut.check', {
      'binding': _binding(id: 'demo.subtitle'),
    }) as Map;
    expect(result['canSubmit'], false);
    await expectLater(
      write('shortcut.bind', {'binding': _binding(id: 'demo.subtitle')}),
      throwsA(_fault('SHORTCUT_CONFLICT')),
    );
    expect(service.snapshot()['revision'], revision);
    expect(backend.callbacks, isEmpty);
  });

  test('system conflict and failed persistence retain the original live registration', () async {
    await write('shortcut.bind', {'binding': _binding()});
    final original = backend.callbacks.keys.single;
    final saved = jsonEncode(store.value);
    backend.fail = true;
    await expectLater(
      write('shortcut.update', {'binding': _binding(code: 'F10')}),
      throwsA(_fault('HOTKEY_UNAVAILABLE')),
    );
    backend.fail = false;
    store.fail = true;
    await expectLater(
      write('shortcut.update', {'binding': _binding(code: 'F10')}),
      throwsA(_fault('PERSISTENCE_FAILED')),
    );
    expect(backend.callbacks.keys, [original]);
    expect(jsonEncode(store.value), saved);
  });

  test('concurrent writers reject stale revision and operation retries are idempotent', () async {
    final request = {
      'binding': _binding(),
      'expectedRevision': 0,
      'operationId': 'same',
    };
    await service.call('shortcut.bind', request);
    await service.call('shortcut.bind', request);
    expect(service.snapshot()['revision'], 1);
    expect(backend.callbacks.length, 1);
    final requests = [
      service.call('shortcut.setEnabled', {
        'id': 'demo.interpretation',
        'enabled': false,
        'expectedRevision': 1,
        'operationId': 'one',
      }),
      service.call('shortcut.unbind', {
        'id': 'demo.interpretation',
        'expectedRevision': 1,
        'operationId': 'two',
      }),
    ];
    await requests.first;
    await expectLater(requests.last, throwsA(_fault('REVISION_CONFLICT')));
  });

  test('restart restores native registration without another bind', () async {
    await write('shortcut.bind', {'binding': _binding()});
    await service.close();
    service = ShortcutCoordinator(backend, store);
    await service.start();
    expect(backend.callbacks.length, 1);
    expect(service.snapshot()['revision'], 1);
    final bindings = service.snapshot()['bindings'] as List;
    expect(bindings.single['registrationState'], 'registered');
    expect(bindings.single['deliveryState'], 'webNotReady');
  });

  test('ready handshake, execution acknowledgement, throttling and stale document rejection', () async {
    await write('shortcut.bind', {'binding': _binding()});
    final messages = <Map<String, Object?>>[];
    service.setSession(
      WebBridgeSession(({required key, dynamic data}) async {
        messages.add({'key': key, 'data': data});
        return null;
      }),
    );
    final ready = await service.call('shortcut.ready', {
      'actionIds': ['web.toggleInterpretation'],
    }) as Map;
    await service.call('shortcut.activate', {
      'documentGeneration': ready['documentGeneration'],
    });
    backend.callbacks.values.single();
    backend.callbacks.values.single();
    await Future<void>.delayed(Duration.zero);
    expect(messages.length, 1);
    final data = messages.single['data'] as Map;
    expect(
      (await service.call('shortcut.complete', {
        ...data,
        'status': 'succeeded',
      })) as Map,
      {'accepted': true},
    );
    expect(
      (await service.call('shortcut.complete', {
        ...data,
        'status': 'succeeded',
      })) as Map,
      {'accepted': false},
    );
    service.setSession(null);
    await expectLater(
      service.call('shortcut.activate', {
        'documentGeneration': ready['documentGeneration'],
      }),
      throwsA(_fault('STALE_SESSION')),
    );
  });

  test(
    'invalid persisted settings are preserved and cannot be overwritten',
    () async {
      await service.close();
      store.value = {'schemaVersion': 99, 'revision': 8, 'bindings': []};
      service = ShortcutCoordinator(backend, store);
      await service.start();
      expect(service.snapshot()['storeError'], isNotNull);
      await expectLater(
        write('shortcut.bind', {'binding': _binding()}),
        throwsA(_fault('PERSISTENCE_FAILED')),
      );
      expect(store.value!['schemaVersion'], 99);
    },
  );

  test(
    'registration failure during restore keeps configuration for retry',
    () async {
      await write('shortcut.bind', {'binding': _binding()});
      await service.close();
      backend.fail = true;
      service = ShortcutCoordinator(backend, store);
      await service.start();
      expect(
        (service.snapshot()['bindings'] as List).single['registrationState'],
        'failed',
      );
      backend.fail = false;
      await service.call('shortcut.retry', {'id': 'demo.interpretation'});
      expect(
        (service.snapshot()['bindings'] as List).single['registrationState'],
        'registered',
      );
      expect(service.snapshot()['revision'], 1);
    },
  );

  test('secondary configuration requests are isolated from main execution and other profiles', () async {
    await write('shortcut.bind', {'binding': _binding()});
    Future<Map<String, Object?>> route(
      String key, {
      String profile = 'builtin',
      Object? data,
    }) => ShortcutRequestRouter.dispatch(
      coordinator: service,
      activeProfile: 'builtin',
      callerProfile: profile,
      callerIsMain: false,
      key: key,
      data: data,
    );
    expect((await route('shortcut.list'))['ok'], true);
    expect(
      ((await route('shortcut.list', profile: 'other'))['error']
          as Map)['code'],
      'FORBIDDEN',
    );
    for (final key in [
      'shortcut.ready',
      'shortcut.activate',
      'shortcut.complete',
      'shortcut.recording',
    ]) {
      expect(
        ((await route(key, data: {}))['error'] as Map)['code'],
        'FORBIDDEN',
      );
    }
    final result = await route(
      'shortcut.setEnabled',
      data: {
        'id': 'demo.interpretation',
        'enabled': false,
        'expectedRevision': 1,
        'operationId': 'secondary-disable',
      },
    );
    expect(result['ok'], true);
    expect(backend.callbacks, isEmpty);
  });
}
