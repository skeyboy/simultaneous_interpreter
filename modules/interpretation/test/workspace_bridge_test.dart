import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_core/interpreter_core.dart';
import 'package:interpreter_logging/logging.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_interpretation/src/application/workspace_bridge.dart';

class FakeWindows implements DesktopWindows {
  @override
  Future<Map<String, Object?>> openLogs() async => {'id': 99};
  bool pinned = false;
  int opens = 0;
  WindowCreateOptions? lastOptions;
  @override
  Future<Map<String, Object?>> setSize(WindowSizeOptions options) async => {
    'mode': options.mode,
  };
  @override
  Future<void> startDragging() async {}
  @override
  Future<Map<String, Object?>> open([
    WindowCreateOptions options = const WindowCreateOptions(),
  ]) async {
    lastOptions = options;
    return {'id': ++opens};
  }

  @override
  Future<Map<String, Object?>> getContext() async => {
    'data': lastOptions?.data,
  };
  @override
  Future<Map<String, Object?>> getState() async => {'alwaysOnTop': pinned};
  @override
  Future<Map<String, Object?>> setAlwaysOnTop(bool enabled) async {
    pinned = enabled;
    return getState();
  }
}

class FakeAppInfo implements AppInfo {
  @override
  String get name => 'test';
  @override
  String get platform => 'windows';
}

void main() {
  test(
    'generated bindings merge APIs and preserve observers and errors',
    () async {
      final completed = <String>[];
      final bindings = WorkspaceBridgeModuleBindings(
        systemBridgeApi: SystemBridgeApi(FakeAppInfo()),
        windowBridgeApi: WindowBridgeApi(FakeWindows()),
        logBridgeApi: LogBridgeApi(AppLogger()),
        echoBridgeApi: EchoBridgeApi(),
      );
      final registry = BridgeRegistry();
      addTearDown(registry.dispose);
      final created = <String>[];
      bindings.registerInto(
        registry,
        dispatcherFactory: (name) {
          created.add(name);
          return BridgeDispatcher(
            onCompleted: (key, ok, _) {
              completed.add('$name:$key:$ok');
            },
          );
        },
      );
      expect(created, [
        'interpreterBridge',
        'windowBridge',
        'logBridge',
        'echoBridge',
      ]);
      expect(registry.names, created);
      for (final handler in ['interpreterBridge', 'windowBridge']) {
        expect(
          (await registry.dispatch(handler, {
            'key': 'window.getState',
          }))['result'],
          {'alwaysOnTop': false},
        );
      }
      for (final handler in ['interpreterBridge', 'logBridge']) {
        expect(
          await registry.dispatch(handler, {'key': 'log.write', 'data': null}),
          {'ok': true, 'result': null},
        );
        for (final data in [
          [],
          {'message': 1},
          {'level': 'unknown'},
          {'level': 1},
        ]) {
          final response = await registry.dispatch(handler, {
            'key': 'log.write',
            'data': data,
          });
          expect((response['error'] as Map)['code'], 'INVALID_REQUEST');
        }
      }
      expect(completed, contains('interpreterBridge:log.write:true'));
      expect(completed, contains('logBridge:log.write:false'));
      expect(() => bindings.createDispatcher('unknown'), throwsArgumentError);
    },
  );

  test(
    'registries retain independent dependencies and dynamic lifecycle',
    () async {
      final firstWindows = FakeWindows();
      final secondWindows = FakeWindows();
      final first = createWorkspaceRegistry(
        appInfo: FakeAppInfo(),
        windows: firstWindows,
      );
      final second = createWorkspaceRegistry(
        appInfo: FakeAppInfo(),
        windows: secondWindows,
      );
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      final changes = <String>[];
      final subscription = first.changes.listen(
        (event) => changes.add('${event.name}:${event.added}'),
      );
      addTearDown(subscription.cancel);
      await first.dispatch('windowBridge', {
        'key': 'window.setAlwaysOnTop',
        'data': {'enabled': true},
      });
      expect(firstWindows.pinned, true);
      expect(secondWindows.pinned, false);
      expect(
        (await first.dispatch('interpreterBridge', {
          'key': 'window.getState',
        }))['result'],
        {'alwaysOnTop': true},
      );
      first.registerCallback('runtimeBridge', (data) => data);
      expect(
        (await first.dispatch('runtimeBridge', {
          'key': 'invoke',
          'data': 'live',
        }))['result'],
        'live',
      );
      first.unregister('runtimeBridge');
      first.unregister('windowBridge');
      expect(changes, [
        'runtimeBridge:true',
        'runtimeBridge:false',
        'windowBridge:false',
      ]);
      first.dispose();
      expect(
        (await second.dispatch('windowBridge', {
          'key': 'window.getState',
        }))['ok'],
        true,
      );
    },
  );

  test('module conflicts fail before registering any additional handlers', () {
    final bindings = WorkspaceBridgeModuleBindings(
      systemBridgeApi: SystemBridgeApi(FakeAppInfo()),
      windowBridgeApi: WindowBridgeApi(FakeWindows()),
      logBridgeApi: LogBridgeApi(AppLogger()),
      echoBridgeApi: EchoBridgeApi(),
    );
    final registry = BridgeRegistry()
      ..registerCallback('logBridge', (_) => null);
    addTearDown(registry.dispose);
    expect(() => bindings.registerInto(registry), throwsStateError);
    expect(registry.names, ['logBridge']);
  });

  test('workspace namespaces expose only their own method groups', () async {
    final registry = createWorkspaceRegistry(
      appInfo: FakeAppInfo(),
      windows: FakeWindows(),
    );
    final request = {'key': 'window.getState'};
    expect((await registry.dispatch('windowBridge', request))['ok'], true);
    expect(
      ((await registry.dispatch('logBridge', request))['error'] as Map)['code'],
      'METHOD_NOT_FOUND',
    );
    expect(
      (await registry.dispatch('echoBridge', {
        'key': 'invoke',
        'data': [
          null,
          {'text': '中文'},
        ],
      }))['result'],
      [
        null,
        {'text': '中文'},
      ],
    );
    registry.dispose();
  });
  test(
    'business bridge delegates window operations and rejects invalid pin data',
    () async {
      final windows = FakeWindows();
      final bridge = createWorkspaceBridge(
        appInfo: FakeAppInfo(),
        windows: windows,
      );
      Future<Map<String, Object?>> call(String method, [Object? params]) =>
          bridge.dispatch({'key': method, 'data': params});
      expect((await call('app.info'))['result'], {
        'name': 'test',
        'platform': 'windows',
      });
      expect((await call('window.open'))['result'], {'id': 1});
      expect(
        (await call('window.setAlwaysOnTop', {'enabled': true}))['result'],
        {'alwaysOnTop': true},
      );
      for (final invalid in [
        null,
        {},
        {'enabled': 'true'},
        [],
      ]) {
        expect(
          ((await call('window.setAlwaysOnTop', invalid))['error']
              as Map)['code'],
          'INVALID_REQUEST',
        );
        expect(windows.pinned, true);
      }
      expect(
        (await call('window.setAlwaysOnTop', {'enabled': false}))['result'],
        {'alwaysOnTop': false},
      );
      final payload = {
        'nested': [
          null,
          {'text': '中文'},
        ],
      };
      expect(
        (await call('window.open', {
          'title': '自定义窗口',
          'width': 800,
          'height': 600,
          'x': -100,
          'alwaysOnTop': true,
          'data': payload,
        }))['ok'],
        true,
      );
      expect(windows.lastOptions!.title, '自定义窗口');
      expect(windows.lastOptions!.x, -100);
      expect(windows.lastOptions!.alwaysOnTop, true);
      expect((await call('window.getContext'))['result'], {'data': payload});
      final callsBefore = windows.opens;
      for (final invalid in [
        [],
        {'width': 0},
        {'height': 1.2},
        {'title': ''},
        {'x': null},
        {'alwaysOnTop': 'true'},
        {'url': 'https://example.com'},
      ]) {
        expect(
          ((await call('window.open', invalid))['error'] as Map)['code'],
          'INVALID_REQUEST',
        );
      }
      expect(windows.opens, callsBefore);
      expect((await call('system.ping'))['result'], null);
    },
  );
}
