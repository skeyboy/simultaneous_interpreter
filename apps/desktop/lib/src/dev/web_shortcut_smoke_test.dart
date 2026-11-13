import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:interpreter_webview/interpreter_webview.dart';

bool _started = false;

/// Opt-in actual WebView -> Dart -> Win32 -> SendInput -> JS verification.
Future<void> runWebShortcutSmokeTest(WebBridgeSession session) async {
  if (_started ||
      !kDebugMode ||
      !const bool.fromEnvironment('WEB_SHORTCUT_SMOKE_TEST')) {
    return;
  }
  _started = true;
  Map<String, Object?> report;
  try {
    final result = await session
        .callJsFunction('webShortcutDemo.verifyNative')
        .timeout(const Duration(seconds: 25));
    report = {'passed': (result as Map)['passed'] == true, 'result': result};
  } catch (error, stack) {
    report = {'passed': false, 'error': '$error', 'stack': '$stack'};
  }
  debugPrint('WEB_SHORTCUT_SMOKE_TEST: ${jsonEncode(report)}');
  const output = String.fromEnvironment('WEB_SHORTCUT_SMOKE_REPORT');
  if (output.isNotEmpty) await File(output).writeAsString(jsonEncode(report));
  await const MethodChannel('interpreter/windows')
      .invokeMethod<void>('debug.exitApplication');
}
