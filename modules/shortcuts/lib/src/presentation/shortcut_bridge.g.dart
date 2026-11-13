// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shortcut_bridge.dart';

// **************************************************************************
// BridgeModuleGenerator
// **************************************************************************

class ShortcutBridgeModuleBindings extends BridgeModuleBindings {
  const ShortcutBridgeModuleBindings({required this.shortcutBridgeApi});
  final ShortcutBridgeApi shortcutBridgeApi;
  @override
  List<String> get handlerNames => const ["shortcutBridge"];
  @override
  void registerMethods(String handlerName, BridgeDispatcher dispatcher) {
    switch (handlerName) {
      case "shortcutBridge":
        dispatcher.register(
          "shortcut.capabilities",
          (data) => this.shortcutBridgeApi.capabilities(),
        );
        dispatcher.register(
          "shortcut.list",
          (data) => this.shortcutBridgeApi.list(),
        );
        dispatcher.register(
          "shortcut.check",
          (data) => this.shortcutBridgeApi.check(data),
        );
        dispatcher.register(
          "shortcut.bind",
          (data) => this.shortcutBridgeApi.bind(data),
        );
        dispatcher.register(
          "shortcut.update",
          (data) => this.shortcutBridgeApi.update(data),
        );
        dispatcher.register(
          "shortcut.unbind",
          (data) => this.shortcutBridgeApi.unbind(data),
        );
        dispatcher.register(
          "shortcut.setEnabled",
          (data) => this.shortcutBridgeApi.setEnabled(data),
        );
        dispatcher.register(
          "shortcut.retry",
          (data) => this.shortcutBridgeApi.retry(data),
        );
        dispatcher.register(
          "shortcut.ready",
          (data) => this.shortcutBridgeApi.ready(data),
        );
        dispatcher.register(
          "shortcut.activate",
          (data) => this.shortcutBridgeApi.activate(data),
        );
        dispatcher.register(
          "shortcut.complete",
          (data) => this.shortcutBridgeApi.complete(data),
        );
        dispatcher.register(
          "shortcut.recording",
          (data) => this.shortcutBridgeApi.recording(data),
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
