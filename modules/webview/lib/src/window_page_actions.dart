import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// One native title-bar action receiver per window's Flutter engine.
class WindowPageActions {
  WindowPageActions(this.onRefresh);
  static const channel = MethodChannel('interpreter/page_actions');
  static bool _debugExtensionRegistered = false;
  final Future<void> Function() onRefresh;
  bool _disposed = false;
  bool _enabled = false;
  bool _refreshing = false;

  void attach() {
    if (kDebugMode && !_debugExtensionRegistered) {
      _debugExtensionRegistered = true;
      developer.registerExtension('ext.interpreter.captionRefresh', (
        _,
        _,
      ) async {
        try {
          await channel.invokeMethod<void>('debug.clickRefresh');
          return developer.ServiceExtensionResponse.result('{"clicked":true}');
        } catch (error) {
          return developer.ServiceExtensionResponse.error(
            developer.ServiceExtensionResponse.extensionError,
            error.toString(),
          );
        }
      });
    }
    channel.setMethodCallHandler((call) async {
      if (call.method != 'refreshPage') throw MissingPluginException();
      if (_disposed || !_enabled || _refreshing) return;
      if (kDebugMode) debugPrint('Title-bar refresh requested');
      _refreshing = true;
      try {
        await onRefresh();
      } finally {
        _refreshing = false;
      }
    });
  }

  Future<void> setEnabled(bool value) async {
    if (_disposed) return;
    _enabled = value;
    try {
      await channel.invokeMethod<void>('setRefreshEnabled', value);
    } on MissingPluginException {
      // Other platforms and widget tests do not have the Windows caption.
    } on PlatformException catch (error) {
      debugPrint('Could not update title-bar refresh: $error');
    }
  }

  void dispose() {
    unawaited(setEnabled(false));
    _disposed = true;
    channel.setMethodCallHandler(null);
  }
}
