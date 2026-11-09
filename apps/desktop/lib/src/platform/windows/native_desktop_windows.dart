import 'package:interpreter_logging/logging.dart';
import 'package:flutter/services.dart';
import 'package:interpreter_core/interpreter_core.dart';

class NativeDesktopWindows implements DesktopWindows {
  static void installExitHandler(Future<void> Function() prepareExit) {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'prepareExit') throw MissingPluginException();
      await prepareExit();
      return null;
    });
  }

  static const _channel = MethodChannel('interpreter/windows');
  Future<Map<String, Object?>> _invoke(String method, [Object? args]) async {
    try {
      final result = Map<String, Object?>.from(
        await _channel.invokeMapMethod<String, Object?>(method, args) ?? {},
      );
      AppLogger.instance.debug(
        'window.$method completed',
        source: 'windows',
        data: {...result}..remove('data'),
      );
      return result;
    } catch (error, stack) {
      AppLogger.instance.error(
        'window.$method failed',
        source: 'windows',
        error: error,
        stackTrace: stack,
      );
      rethrow;
    }
  }

  @override
  Future<Map<String, Object?>> openLogs() => _invoke('logs.open');
  @override
  Future<Map<String, Object?>> open([
    WindowCreateOptions options = const WindowCreateOptions(),
  ]) =>
      _invoke('open', WindowCreateOptions.fromJson(options.toJson()).toJson());
  @override
  Future<Map<String, Object?>> setAlwaysOnTop(bool enabled) =>
      _invoke('setAlwaysOnTop', enabled);
  @override
  Future<Map<String, Object?>> getState() => _invoke('getState');
  @override
  Future<Map<String, Object?>> getContext() => _invoke('getContext');
}
