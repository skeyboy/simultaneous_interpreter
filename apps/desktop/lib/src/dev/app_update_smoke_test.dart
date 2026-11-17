import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:interpreter_webview/interpreter_webview.dart';

bool _started = false;

/// Opt-in actual WebView -> raw handler -> root engine -> Win32 version check.
Future<void> runAppUpdateSmokeTest(WebBridgeSession session) async {
  if (_started ||
      !kDebugMode ||
      !const bool.fromEnvironment('APP_UPDATE_SMOKE_TEST')) {
    return;
  }
  _started = true;
  Map<String, Object?> report;
  try {
    final result = await session
        .callJsFunction('appUpdateSmoke.verify')
        .timeout(const Duration(seconds: 20));
    report = {'passed': (result as Map)['passed'] == true, 'result': result};
  } catch (error, stack) {
    report = {'passed': false, 'error': '$error', 'stack': '$stack'};
  }
  const output = String.fromEnvironment('APP_UPDATE_SMOKE_REPORT');
  if (output.isNotEmpty) await File(output).writeAsString(jsonEncode(report));
  debugPrint('APP_UPDATE_SMOKE_TEST: ${jsonEncode(report)}');
  await const MethodChannel('interpreter/windows')
      .invokeMethod<void>('debug.exitApplication');
}
