import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';

import 'shortcut_messages.dart';
part 'shortcut_bridge.g.dart';

@BridgeApi(handlers: ['shortcutBridge'])
class ShortcutBridgeApi {
  ShortcutBridgeApi(this.invoke);
  final Future<Object?> Function(String, Object?) invoke;
  Future<Object?> _call(String key, Object? data) async {
    try {
      return await invoke(key, data);
    } on BridgeFault catch (error) {
      throw BridgeFault(error.code, shortcutMessage(error.code));
    } on FormatException {
      throw BridgeFault('INVALID_REQUEST', shortcutMessage('INVALID_REQUEST'));
    }
  }

  @BridgeMethod('shortcut.capabilities')
  Future<Object?> capabilities() => _call('shortcut.capabilities', null);
  @BridgeMethod('shortcut.list')
  Future<Object?> list() => _call('shortcut.list', null);
  @BridgeMethod('shortcut.check')
  Future<Object?> check(Object? data) => _call('shortcut.check', data);
  @BridgeMethod('shortcut.bind')
  Future<Object?> bind(Object? data) => _call('shortcut.bind', data);
  @BridgeMethod('shortcut.update')
  Future<Object?> update(Object? data) => _call('shortcut.update', data);
  @BridgeMethod('shortcut.unbind')
  Future<Object?> unbind(Object? data) => _call('shortcut.unbind', data);
  @BridgeMethod('shortcut.setEnabled')
  Future<Object?> setEnabled(Object? data) =>
      _call('shortcut.setEnabled', data);
  @BridgeMethod('shortcut.retry')
  Future<Object?> retry(Object? data) => _call('shortcut.retry', data);
  @BridgeMethod('shortcut.ready')
  Future<Object?> ready(Object? data) => _call('shortcut.ready', data);
  @BridgeMethod('shortcut.activate')
  Future<Object?> activate(Object? data) => _call('shortcut.activate', data);
  @BridgeMethod('shortcut.complete')
  Future<Object?> complete(Object? data) => _call('shortcut.complete', data);
  @BridgeMethod('shortcut.recording')
  Future<Object?> recording(Object? data) => _call('shortcut.recording', data);
}

@BridgeModule(apis: [ShortcutBridgeApi])
class ShortcutBridgeModule {}
