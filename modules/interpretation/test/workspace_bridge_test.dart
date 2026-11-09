import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_core/interpreter_core.dart';
import 'package:interpreter_interpretation/src/application/workspace_bridge.dart';

class FakeWindows implements DesktopWindows {
  @override
  Future<Map<String, Object?>> openLogs() async => {'id': 99};
  bool pinned = false;
  int opens = 0;
  WindowCreateOptions? lastOptions;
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
  test('workspace namespaces expose only their own method groups', () async {
    final registry = createWorkspaceRegistry(
      appInfo: FakeAppInfo(),
      windows: FakeWindows(),
    );
    final request = {'version': 1, 'id': 'a', 'method': 'window.getState'};
    expect((await registry.dispatch('windowBridge', request))['ok'], true);
    expect(
      ((await registry.dispatch('logBridge', request))['error'] as Map)['code'],
      'METHOD_NOT_FOUND',
    );
    expect(
      (await registry.dispatch('echoBridge', {
        'version': 1,
        'id': 'b',
        'method': 'invoke',
        'params': [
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
          bridge.dispatch({
            'version': 1,
            'id': 'test',
            'method': method,
            'params': params,
          });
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
