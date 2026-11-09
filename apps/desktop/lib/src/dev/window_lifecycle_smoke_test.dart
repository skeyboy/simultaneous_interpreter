import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:interpreter_core/interpreter_core.dart';
import 'package:interpreter_logging/logging.dart';

/// Close real child engines while their JS -> Dart requests are still pending.
Future<void> runWindowLifecycleSmokeTest(
  DesktopWindows windows,
  AppLogger logger,
  Map<String, Object?> context,
) async {
  if (!kDebugMode ||
      !const bool.fromEnvironment('WINDOW_LIFECYCLE_SMOKE_TEST') ||
      context['isMain'] != true) {
    return;
  }
  const channel = MethodChannel('interpreter/windows');
  Future<void> waitUntil(Future<bool> Function() condition) async {
    final watch = Stopwatch()..start();
    while (!await condition()) {
      if (watch.elapsed > const Duration(seconds: 12)) {
        throw StateError('Lifecycle condition timed out');
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  try {
    // Reopening also makes the host reclaim each destroyed child object.
    for (var cycle = 0; cycle < 4; cycle++) {
      final children = <Map<String, Object?>>[];
      for (var index = 0; index < 2; index++) {
        children.add(
          await windows.open(
            WindowCreateOptions(data: {'lifecycleToken': '$cycle-$index'}),
          ),
        );
      }
      for (var index = 0; index < children.length; index++) {
        final child = children[index];
        await waitUntil(
          () async => (await logger.read()).any(
            (entry) =>
                entry['windowId'] == child['id'] &&
                entry['message'] == 'lifecycle-request-pending' &&
                entry['data'] == '{"token":"$cycle-$index"}',
          ),
        );
      }
      for (final child in children) {
        await channel.invokeMethod<void>('debug.closeSecondary', child['id']);
      }
      for (final child in children) {
        await waitUntil(
          () async =>
              await channel.invokeMethod<bool>(
                'debug.secondaryExists',
                child['id'],
              ) ==
              false,
        );
      }
    }
    debugPrint(
      'WINDOW_LIFECYCLE_SMOKE_TEST: passed (8 child engines closed during pending RPC)',
    );
    await channel.invokeMethod<void>('debug.exitApplication');
  } catch (error, stack) {
    debugPrint('WINDOW_LIFECYCLE_SMOKE_TEST_FAILED: $error\n$stack');
    await channel.invokeMethod<void>('debug.exitApplication');
  }
}
