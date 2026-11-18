import 'package:interpreter_localization/interpreter_localization.dart';
import 'package:interpreter_logging/logging.dart';
import 'package:interpreter_core/interpreter_core.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'language_bridge.dart';

part 'workspace_bridge.g.dart';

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

@BridgeApi(handlers: [BridgeRegistry.defaultHandlerName])
class SystemBridgeApi {
  SystemBridgeApi(this.info);
  final AppInfo info;

  @BridgeMethod('app.info')
  Map<String, Object?> appInfo() => {
    'name': info.name,
    'platform': info.platform,
  };

  @BridgeMethod('system.ping')
  Object? ping(Object? data) => data;

  @BridgeMethod('changeLang')
  Future<Map<String, Object?>> changeLang(Object? data) =>
      changeAppLanguage(data);
}

@BridgeApi(handlers: [BridgeRegistry.defaultHandlerName, 'windowBridge'])
class WindowBridgeApi {
  WindowBridgeApi(this.windows);
  final DesktopWindows windows;

  @BridgeMethod('window.openLogs')
  Future<Map<String, Object?>> openLogs() => windows.openLogs();

  @BridgeMethod('window.open')
  Future<Map<String, Object?>> open(Object? data) => windows.open(
    WindowCreateOptions.fromJson(
      data == null
          ? {'title': AppBranding.inText(t.native.secondaryTitle, t.appTitle)}
          : data is Map && !data.containsKey('title')
          ? {
              ...data,
              'title': AppBranding.inText(t.native.secondaryTitle, t.appTitle),
            }
          : data,
    ),
  );

  @BridgeMethod('window.getContext')
  Future<Map<String, Object?>> getContext() => windows.getContext();

  @BridgeMethod('window.getState')
  Future<Map<String, Object?>> getState() => windows.getState();

  @BridgeMethod('window.setAlwaysOnTop')
  Future<Map<String, Object?>> setAlwaysOnTop(Object? data) {
    if (data is! Map || data['enabled'] is! bool) {
      throw const FormatException('enabled must be bool');
    }
    return windows.setAlwaysOnTop(data['enabled'] as bool);
  }
}

@BridgeApi(handlers: [BridgeRegistry.defaultHandlerName, 'logBridge'])
class LogBridgeApi {
  LogBridgeApi(this.logs);
  final AppLogger logs;

  @BridgeMethod('log.write')
  void write(Object? data) {
    if (data == null) {
      logs.info('', source: 'js');
      return;
    }
    if (data is! Map ||
        (data['message'] != null && data['message'] is! String)) {
      throw const FormatException('Invalid log message');
    }
    final level = data['level'] ?? 'info';
    if (level is! String || !AppLogger.levels.contains(level)) {
      throw const FormatException('Invalid log level');
    }
    logs.write(
      level,
      data['message'] as String? ?? '',
      source: 'js',
      data: data['data'],
    );
  }
}

@BridgeApi(handlers: ['echoBridge'])
class EchoBridgeApi {
  @BridgeMethod('invoke')
  Object? invoke(Object? data) => data;
}

@BridgeApi(handlers: ['runtimeBridge'])
class RuntimeBridgeApi {
  @BridgeMethod('invoke')
  Map<String, Object?> invoke(Object? data) => {
    'handlerName': 'runtimeBridge',
    'data': data,
  };
}

@BridgeModule(apis: [RuntimeBridgeApi])
class RuntimeBridgeModule {}

@BridgeModule(
  apis: [SystemBridgeApi, WindowBridgeApi, LogBridgeApi, EchoBridgeApi],
)
class WorkspaceBridgeModule {}

WorkspaceBridgeModuleBindings _bindings(
  AppInfo info,
  DesktopWindows windows,
  AppLogger logs,
) => WorkspaceBridgeModuleBindings(
  systemBridgeApi: SystemBridgeApi(info),
  windowBridgeApi: WindowBridgeApi(windows),
  logBridgeApi: LogBridgeApi(logs),
  echoBridgeApi: EchoBridgeApi(),
);

BridgeDispatcher createWorkspaceBridge({
  required AppInfo appInfo,
  required DesktopWindows windows,
  AppLogger? logger,
}) {
  final logs = logger ?? AppLogger.instance;
  return _bindings(appInfo, windows, logs).createDispatcher(
    BridgeRegistry.defaultHandlerName,
    dispatcherFactory: (name) => _dispatcher(name, logs),
  );
}

BridgeRegistry createWorkspaceRegistry({
  required AppInfo appInfo,
  required DesktopWindows windows,
  AppLogger? logger,
}) {
  final logs = logger ?? AppLogger.instance;
  final registry = BridgeRegistry();
  _bindings(appInfo, windows, logs).registerInto(
    registry,
    dispatcherFactory: (name) => _dispatcher(name, logs),
  );
  return registry;
}
