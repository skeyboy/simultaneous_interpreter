import 'dart:async';

import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';

import 'shortcut_coordinator.dart';
import '../presentation/shortcut_messages.dart';

/// Accepts only context supplied by the native engine transport, never by JS.
class ShortcutRequestRouter {
  static Future<Map<String, Object?>> dispatch({
    required ShortcutCoordinator? coordinator,
    required String? activeProfile,
    required String callerProfile,
    required bool callerIsMain,
    required String key,
    Object? data,
  }) async {
    Map<String, Object?> error(String code) => {
      'ok': false,
      'error': {'code': code, 'message': shortcutMessage(code)},
    };
    if (coordinator == null || activeProfile != callerProfile)
      return error('FORBIDDEN');
    if (!callerIsMain &&
        {
          'shortcut.ready',
          'shortcut.activate',
          'shortcut.complete',
          'shortcut.recording',
        }.contains(key)) {
      return error('FORBIDDEN');
    }
    try {
      return {
        'ok': true,
        'result': await coordinator
            .call(key, data)
            .timeout(const Duration(seconds: 10)),
      };
    } on BridgeFault catch (fault) {
      return error(fault.code);
    } on FormatException {
      return error('INVALID_REQUEST');
    } on TimeoutException {
      return error('TIMEOUT');
    }
  }
}
