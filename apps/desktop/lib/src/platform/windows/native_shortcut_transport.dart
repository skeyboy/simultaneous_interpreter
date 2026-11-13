import 'dart:async';

import 'package:flutter/services.dart';
import 'package:interpreter_shortcuts/interpreter_shortcuts.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_webview/interpreter_webview.dart';

/// Each engine has a client; only the main engine owns the coordinator/backend.
class NativeShortcutTransport {
  static final instance = NativeShortcutTransport();
  static const _channel = MethodChannel('interpreter/shortcuts');
  bool isMain = false;
  String? profile;
  ShortcutCoordinator? coordinator;
  final webShortcuts = WebShortcutCoordinator(WindowsWebShortcutBackend());
  WebBridgeSession? _session;
  Future<void> initialize(bool main) async {
    isMain = main;
    if (main) {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'page.fired') {
          await webShortcuts.fired(call.arguments);
          return null;
        }
        if (call.method != 'dispatch') throw MissingPluginException();
        final data = Map<String, Object?>.from(call.arguments as Map);
        return ShortcutRequestRouter.dispatch(
          coordinator: coordinator,
          activeProfile: profile,
          callerProfile: data['profileId'] as String,
          callerIsMain: data['isMain'] == true,
          key: data['key'] as String,
          data: data['data'],
        );
      });
    }
  }

  void setDocumentSession(WebBridgeSession? session) {
    if (isMain) webShortcuts.setSession(session);
  }

  Future<Object?> applyWebConfiguration(Object? input) async {
    if (!isMain) return const WebShortcutFault('forbidden').result;
    return webShortcuts.apply(input);
  }

  Future<void> activateProfile(String id) async {
    profile = id;
    await _channel.invokeMethod<void>('profile', id);
    if (!isMain) return;
    final previous = coordinator;
    coordinator = null;
    await previous?.close();
    if (previous != null &&
        (previous.snapshot()['cleanupPending'] as int) > 0) {
      throw StateError('Previous shortcut registrations could not be released');
    }
    coordinator = ShortcutCoordinator(
      HotkeyManagerBackend(),
      FileShortcutStore(id),
    );
    await coordinator!.start();
    coordinator!.setSession(_session);
  }

  void setSession(WebBridgeSession? value) {
    _session = value;
    if (isMain) coordinator?.setSession(value);
  }

  Future<Object?> call(String key, Object? data) async {
    Map<String, Object?>? result;
    try {
      result = await _channel
          .invokeMapMethod<String, Object?>('call', {'key': key, 'data': data})
          .timeout(const Duration(seconds: 12));
    } on TimeoutException {
      throw BridgeFault('TIMEOUT', shortcutMessage('TIMEOUT'));
    } on PlatformException catch (error) {
      throw BridgeFault(error.code, shortcutMessage(error.code));
    }
    if (result?['ok'] != true) {
      final error = result?['error'] as Map?;
      final code = error?['code'] as String? ?? 'BACKEND_UNAVAILABLE';
      throw BridgeFault(code, shortcutMessage(code));
    }
    return result!['result'];
  }

  Future<void> close() async {
    if (isMain) await webShortcuts.close();
    await coordinator?.close();
    coordinator = null;
  }
}
