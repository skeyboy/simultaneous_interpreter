import 'package:flutter/services.dart';

/// Host-owned, per-Windows-user site grants; no page-controlled storage.
class MicrophonePermissionStore {
  static const _channel = MethodChannel('interpreter/windows');

  static Future<bool> contains(String origin) async =>
      await _channel
          .invokeMethod<bool>('microphone.hasGrant', origin)
          .timeout(const Duration(seconds: 3)) ??
      false;

  static Future<void> remember(String origin) => _channel
      .invokeMethod<void>('microphone.rememberGrant', origin)
      .timeout(const Duration(seconds: 3));

  static Future<void> revoke(String origin) => _channel
      .invokeMethod<void>('microphone.revokeGrant', origin)
      .timeout(const Duration(seconds: 3));
}
