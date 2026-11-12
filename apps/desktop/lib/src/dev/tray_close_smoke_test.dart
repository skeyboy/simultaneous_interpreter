import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../close_confirmation.dart';

/// The native tray smoke test drives WM_CLOSE, then needs a UI decision before
/// checking HWND visibility. Wait for the dialog's frame rather than bypassing
/// the native confirmation path. This responder is removed from Release builds.
void installTrayCloseSmokeTest(
  CloseConfirmationController controller,
  List<String> arguments,
) {
  if (!kDebugMode ||
      !arguments.any((value) => value.startsWith('--tray-smoke-report='))) {
    return;
  }
  controller.addListener(() {
    if (!controller.isOpen) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!controller.isOpen) return;
      controller.finish('hide');
      debugPrint('TRAY_CLOSE_CONFIRMATION_SMOKE_TEST: passed');
    });
  });
}
