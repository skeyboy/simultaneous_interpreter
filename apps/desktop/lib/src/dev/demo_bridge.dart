import 'package:flutter/foundation.dart';
import 'package:interpreter_core/interpreter_core.dart';
import 'package:interpreter_interpretation/interpreter_interpretation.dart';
import 'package:interpreter_logging/logging.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_shortcuts/interpreter_shortcuts.dart';
import 'package:interpreter_app_update/interpreter_app_update.dart';

import '../platform/windows/native_shortcut_transport.dart';
import '../platform/windows/native_app_update.dart';

part 'demo_bridge.g.dart';

/// The app explicitly selects which shared business APIs its demo exposes.
@BridgeModule(
  apis: [SystemBridgeApi, WindowBridgeApi, LogBridgeApi, EchoBridgeApi],
)
class DemoBridgeModule {}

@BridgeApi(handlers: ['runtimeBridge'])
class DemoRuntimeApi {
  @BridgeMethod('invoke')
  Map<String, Object?> invoke(Object? data) => {
    'handlerName': 'runtimeBridge',
    'data': data,
  };
}

@BridgeModule(apis: [DemoRuntimeApi])
class DemoRuntimeModule {}

@BridgeApi(handlers: ['smokeBridge'])
class DemoSmokeApi {
  @BridgeMethod('invoke')
  void report(Object? data) {
    if (data is Map && data['kind'] == 'handlers') {
      debugPrint('HANDLER_SMOKE_TEST: ${data['report']}');
    } else {
      debugPrint('WINDOW_SMOKE_TEST: ${data is Map ? data['report'] : data}');
    }
  }
}

@BridgeModule(apis: [DemoSmokeApi])
class DemoSmokeModule {}

@BridgeApi(handlers: ['runtimeBridge'])
class DemoLifecycleApi {
  DemoLifecycleApi(this.logs);
  final AppLogger logs;

  @BridgeMethod('invoke')
  Future<Object?> invoke(Object? data) async {
    logs.info('lifecycle-request-pending', source: 'smoke', data: data);
    await Future<void>.delayed(const Duration(seconds: 30));
    return data;
  }
}

@BridgeModule(apis: [DemoLifecycleApi])
class DemoLifecycleModule {}

BridgeRegistry createDemoRegistry({
  required AppInfo appInfo,
  required DesktopWindows windows,
  AppLogger? logger,
}) {
  final logs = logger ?? AppLogger.instance;
  final registry = BridgeRegistry();
  registerAppUpdateHandlers(
    registry,
    getVersion: NativeAppUpdate.instance.getVersion,
    update: NativeAppUpdate.instance.update,
  );
  DemoBridgeModuleBindings(
    systemBridgeApi: SystemBridgeApi(appInfo),
    windowBridgeApi: WindowBridgeApi(windows),
    logBridgeApi: LogBridgeApi(logs),
    echoBridgeApi: EchoBridgeApi(),
  ).registerInto(
    registry,
    dispatcherFactory: (name) => BridgeDispatcher(
      onCompleted: (key, ok, elapsed) {
        if (key == 'log.write') return;
        logs.write(
          ok ? 'debug' : 'warning',
          '$key ${ok ? 'OK' : 'FAILED'} (${elapsed.inMilliseconds}ms)',
          source: 'bridge.$name',
        );
      },
    ),
  );
  if (const bool.fromEnvironment('WINDOW_SMOKE_TEST')) {
    DemoSmokeModuleBindings(demoSmokeApi: DemoSmokeApi())
        .registerInto(registry);
  }
  ShortcutBridgeModuleBindings(
    shortcutBridgeApi: ShortcutBridgeApi(NativeShortcutTransport.instance.call),
  ).registerInto(registry);
  registerWebShortcutHandler(
    registry,
    NativeShortcutTransport.instance.applyWebConfiguration,
  );
  if (kDebugMode && const bool.fromEnvironment('WEB_SHORTCUT_SMOKE_TEST')) {
    registry.registerRawCallback('webShortcutSmoke', (arguments) {
      if (arguments.length == 1 && arguments.single == 'state') {
        return WindowsWebShortcutBackend.channel.invokeMethod<Object?>(
          'debug.page.state',
        );
      }
      if (arguments.length != 1 || arguments.single is! List) {
        throw const FormatException('Expected test keys');
      }
      return WindowsWebShortcutBackend.channel.invokeMethod<void>(
        'debug.page.keys',
        arguments.single,
      );
    });
  }
  if (const bool.fromEnvironment('WINDOW_LIFECYCLE_SMOKE_TEST')) {
    DemoLifecycleModuleBindings(demoLifecycleApi: DemoLifecycleApi(logs))
        .registerInto(registry);
  }
  return registry;
}
