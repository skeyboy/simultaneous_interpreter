import 'package:flutter/foundation.dart';
import 'package:interpreter_core/interpreter_core.dart';
import 'package:interpreter_logging/logging.dart';

Future<void> runLogSmokeTest(
  AppLogger logger,
  DesktopWindows windows,
  Map<String, Object?> context,
) async {
  if (!const bool.fromEnvironment('LOG_SMOKE_TEST')) return;
  if (context['isMain'] == true) {
    logger.info(
      'logger-smoke-main',
      source: 'smoke',
      data: {
        'nested': [
          null,
          {'text': '中文日志'},
        ],
      },
    );
    await logger.flush();
    final first = await windows.openLogs();
    final second = await windows.openLogs();
    if (first['id'] != second['id']) {
      throw StateError('Log viewer is not singleton');
    }
    final entries = await logger.read();
    if (!entries.any(
      (entry) =>
          entry['message'] == 'logger-smoke-main' &&
          entry['windowId'] == context['id'],
    )) {
      throw StateError('Native window attribution missing');
    }
    debugPrint('LOG_SMOKE_TEST_MAIN: passed');
  } else if (context['role'] == 'logs') {
    final history = await logger.read();
    if (!history.any(
      (entry) =>
          entry['message'] == 'logger-smoke-main' &&
          entry['source'] == 'smoke' &&
          '${entry['data']}'.contains('中文日志'),
    )) {
      throw StateError('Cross-window history missing');
    }
    debugPrint('LOG_SMOKE_TEST_VIEWER: passed');
  }
}
