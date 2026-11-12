import 'package:flutter/services.dart';

/// Advisory status only; the OS and browser still enforce device access.
class WindowsMicrophoneAccess {
  static const channel = MethodChannel('interpreter/windows');

  static Future<String> status() async {
    try {
      return await channel
              .invokeMethod<String>('microphone.accessStatus')
              .timeout(const Duration(seconds: 3)) ??
          'unspecified';
    } on Exception {
      return 'unspecified';
    }
  }

  static Future<void> openSettings() =>
      channel.invokeMethod<void>('microphone.openSettings');
}
