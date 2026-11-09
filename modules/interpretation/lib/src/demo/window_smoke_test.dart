import 'package:flutter/foundation.dart';
import 'package:interpreter_core/interpreter_core.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';

/// Opt-in real WebView integration check, never enabled by default.
Future<void> runWindowSmokeTest(
  BridgeClient client,
  DesktopWindows windows,
) async {
  if (!const bool.fromEnvironment('WINDOW_SMOKE_TEST')) return;
  try {
    final state = await windows.getState();
    final method = state['isMain'] == true
        ? 'web.windowSmokeTest'
        : 'web.windowStateTest';
    final report = await client.call(method);
    debugPrint('WINDOW_SMOKE_TEST: $report');
  } catch (error) {
    debugPrint('WINDOW_SMOKE_TEST_FAILED: $error');
  }
}
