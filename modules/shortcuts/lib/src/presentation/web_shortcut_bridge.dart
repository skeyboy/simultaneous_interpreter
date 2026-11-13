import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';

void registerWebShortcutHandler(
  BridgeRegistry registry,
  Future<Object?> Function(Object?) apply,
) {
  registry.registerRawCallback('interpreterSetShortcuts', (arguments) {
    // Send malformed arity through the service too: it must release old bindings.
    return apply(arguments.length == 1 ? arguments.single : null);
  });
}
