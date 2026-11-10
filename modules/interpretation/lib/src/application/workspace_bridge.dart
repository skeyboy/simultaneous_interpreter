import 'package:flutter/foundation.dart';
import 'package:interpreter_logging/logging.dart';
import 'package:interpreter_core/interpreter_core.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';

BridgeDispatcher _dispatcher(String name, AppLogger logs) => BridgeDispatcher(
  onCompleted: (method, ok, elapsed) {
    if (method != 'log.write') {
      logs.write(
        ok ? 'debug' : 'warning',
        '$method ${ok ? 'OK' : 'FAILED'} (${elapsed.inMilliseconds}ms)',
        source: 'bridge.$name',
      );
    }
  },
);
void registerSystemHandlers(BridgeDispatcher bridge, AppInfo info) {
  bridge.register(
    'app.info',
    (_) => {'name': info.name, 'platform': info.platform},
  );
  bridge.register('system.ping', (params) => params);
}

void registerWindowHandlers(BridgeDispatcher bridge, DesktopWindows windows) {
  bridge.register('window.openLogs', (_) => windows.openLogs());
  bridge.register(
    'window.open',
    (params) => windows.open(WindowCreateOptions.fromJson(params)),
  );
  bridge.register('window.getContext', (_) => windows.getContext());
  bridge.register('window.getState', (_) => windows.getState());
  bridge.register('window.setAlwaysOnTop', (params) {
    if (params is! Map || params['enabled'] is! bool) {
      throw const FormatException('enabled must be bool');
    }
    return windows.setAlwaysOnTop(params['enabled'] as bool);
  });
}

void registerLogHandlers(BridgeDispatcher bridge, AppLogger logs) {
  bridge.register('log.write', (params) {
    if (params == null) {
      logs.info('', source: 'js');
      return null;
    }
    if (params is! Map ||
        (params['message'] != null && params['message'] is! String)) {
      throw const FormatException('Invalid log message');
    }
    final level = params['level'] ?? 'info';
    if (level is! String || !AppLogger.levels.contains(level)) {
      throw const FormatException('Invalid log level');
    }
    logs.write(
      level,
      params['message'] as String? ?? '',
      source: 'js',
      data: params['data'],
    );
    return null;
  });
}

BridgeDispatcher createWorkspaceBridge({
  required AppInfo appInfo,
  required DesktopWindows windows,
  AppLogger? logger,
}) {
  final logs = logger ?? AppLogger.instance;
  final bridge = _dispatcher(BridgeRegistry.defaultHandlerName, logs);
  registerSystemHandlers(bridge, appInfo);
  registerWindowHandlers(bridge, windows);
  registerLogHandlers(bridge, logs);
  return bridge;
}

BridgeRegistry createWorkspaceRegistry({
  required AppInfo appInfo,
  required DesktopWindows windows,
  AppLogger? logger,
}) {
  final logs = logger ?? AppLogger.instance;
  final registry = BridgeRegistry();
  registry.register(
    BridgeRegistry.defaultHandlerName,
    createWorkspaceBridge(appInfo: appInfo, windows: windows, logger: logs),
  );
  final window = _dispatcher('windowBridge', logs);
  registerWindowHandlers(window, windows);
  registry.register('windowBridge', window);
  final log = _dispatcher('logBridge', logs);
  registerLogHandlers(log, logs);
  registry.register('logBridge', log);
  registry.registerCallback('echoBridge', (params) => params);
  if (const bool.fromEnvironment('WINDOW_SMOKE_TEST')) {
    registry.registerCallback('smokeBridge', (data) {
      if (data is Map && data['kind'] == 'handlers') {
        debugPrint('HANDLER_SMOKE_TEST: ${data['report']}');
      } else {
        debugPrint('WINDOW_SMOKE_TEST: ${data is Map ? data['report'] : data}');
      }
      return null;
    });
  }
  if (const bool.fromEnvironment('WINDOW_LIFECYCLE_SMOKE_TEST')) {
    registry.registerCallback('runtimeBridge', (data) async {
      logs.info('lifecycle-request-pending', source: 'smoke', data: data);
      await Future<void>.delayed(const Duration(seconds: 30));
      return data;
    });
  }
  return registry;
}
