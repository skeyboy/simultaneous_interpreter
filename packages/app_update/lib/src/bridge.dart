import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';

import 'model.dart';

/// Document bindings only. The host owns service lifetime and event delivery.
void registerAppUpdateHandlers(
  BridgeRegistry registry, {
  required Future<UpdateJson> Function() getVersion,
  required Future<Object?> Function(Object?) update,
}) {
  registry.registerRawCallback('getFlutterVersion', (arguments) {
    if (arguments.isNotEmpty)
      throw const UpdateFault(
        'INVALID_REQUEST',
        'getFlutterVersion takes no arguments',
      );
    return getVersion();
  });
  registry.registerRawCallback('appUpdate', (arguments) {
    if (arguments.length != 1)
      throw const UpdateFault(
        'INVALID_REQUEST',
        'appUpdate expects one object',
      );
    return update(arguments.single);
  });
}
