// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'demo_bridge.dart';

// **************************************************************************
// BridgeModuleGenerator
// **************************************************************************

class DemoBridgeModuleBindings extends BridgeModuleBindings {
  const DemoBridgeModuleBindings({
    required this.systemBridgeApi,
    required this.windowBridgeApi,
    required this.logBridgeApi,
    required this.echoBridgeApi,
  });
  final SystemBridgeApi systemBridgeApi;
  final WindowBridgeApi windowBridgeApi;
  final LogBridgeApi logBridgeApi;
  final EchoBridgeApi echoBridgeApi;
  @override
  List<String> get handlerNames => const [
    "interpreterBridge",
    "windowBridge",
    "logBridge",
    "echoBridge",
  ];
  @override
  void registerMethods(String handlerName, BridgeDispatcher dispatcher) {
    switch (handlerName) {
      case "interpreterBridge":
        dispatcher.register(
          "app.info",
          (data) => this.systemBridgeApi.appInfo(),
        );
        dispatcher.register(
          "system.ping",
          (data) => this.systemBridgeApi.ping(data),
        );
        dispatcher.register(
          "changeLang",
          (data) => this.systemBridgeApi.changeLang(data),
        );
        dispatcher.register(
          "window.openLogs",
          (data) => this.windowBridgeApi.openLogs(),
        );
        dispatcher.register(
          "window.open",
          (data) => this.windowBridgeApi.open(data),
        );
        dispatcher.register(
          "window.getContext",
          (data) => this.windowBridgeApi.getContext(),
        );
        dispatcher.register(
          "window.getState",
          (data) => this.windowBridgeApi.getState(),
        );
        dispatcher.register(
          "window.setAlwaysOnTop",
          (data) => this.windowBridgeApi.setAlwaysOnTop(data),
        );
        dispatcher.register("log.write", (data) {
          this.logBridgeApi.write(data);
          return null;
        });
        return;
      case "windowBridge":
        dispatcher.register(
          "window.openLogs",
          (data) => this.windowBridgeApi.openLogs(),
        );
        dispatcher.register(
          "window.open",
          (data) => this.windowBridgeApi.open(data),
        );
        dispatcher.register(
          "window.getContext",
          (data) => this.windowBridgeApi.getContext(),
        );
        dispatcher.register(
          "window.getState",
          (data) => this.windowBridgeApi.getState(),
        );
        dispatcher.register(
          "window.setAlwaysOnTop",
          (data) => this.windowBridgeApi.setAlwaysOnTop(data),
        );
        return;
      case "logBridge":
        dispatcher.register("log.write", (data) {
          this.logBridgeApi.write(data);
          return null;
        });
        return;
      case "echoBridge":
        dispatcher.register(
          "invoke",
          (data) => this.echoBridgeApi.invoke(data),
        );
        return;
      default:
        throw ArgumentError.value(
          handlerName,
          'handlerName',
          'Unknown handler',
        );
    }
  }
}

class DemoRuntimeModuleBindings extends BridgeModuleBindings {
  const DemoRuntimeModuleBindings({required this.demoRuntimeApi});
  final DemoRuntimeApi demoRuntimeApi;
  @override
  List<String> get handlerNames => const ["runtimeBridge"];
  @override
  void registerMethods(String handlerName, BridgeDispatcher dispatcher) {
    switch (handlerName) {
      case "runtimeBridge":
        dispatcher.register(
          "invoke",
          (data) => this.demoRuntimeApi.invoke(data),
        );
        return;
      default:
        throw ArgumentError.value(
          handlerName,
          'handlerName',
          'Unknown handler',
        );
    }
  }
}

class DemoSmokeModuleBindings extends BridgeModuleBindings {
  const DemoSmokeModuleBindings({required this.demoSmokeApi});
  final DemoSmokeApi demoSmokeApi;
  @override
  List<String> get handlerNames => const ["smokeBridge"];
  @override
  void registerMethods(String handlerName, BridgeDispatcher dispatcher) {
    switch (handlerName) {
      case "smokeBridge":
        dispatcher.register("invoke", (data) {
          this.demoSmokeApi.report(data);
          return null;
        });
        return;
      default:
        throw ArgumentError.value(
          handlerName,
          'handlerName',
          'Unknown handler',
        );
    }
  }
}

class DemoLifecycleModuleBindings extends BridgeModuleBindings {
  const DemoLifecycleModuleBindings({required this.demoLifecycleApi});
  final DemoLifecycleApi demoLifecycleApi;
  @override
  List<String> get handlerNames => const ["runtimeBridge"];
  @override
  void registerMethods(String handlerName, BridgeDispatcher dispatcher) {
    switch (handlerName) {
      case "runtimeBridge":
        dispatcher.register(
          "invoke",
          (data) => this.demoLifecycleApi.invoke(data),
        );
        return;
      default:
        throw ArgumentError.value(
          handlerName,
          'handlerName',
          'Unknown handler',
        );
    }
  }
}
