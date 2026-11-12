import 'dev/log_smoke_test.dart';
import 'dev/window_lifecycle_smoke_test.dart';
import 'dart:ui';
import 'package:interpreter_logging/interpreter_logging.dart';
import 'platform/windows/native_log_transport.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interpreter_core/interpreter_core.dart';
import 'package:interpreter_interpretation/interpreter_interpretation.dart';
import 'package:interpreter_localization/interpreter_localization.dart';
import 'desktop_runtime.dart';
import 'startup_page.dart';
import 'package:flutter/foundation.dart';
import '../di.dart';
import 'app.dart';
import 'platform/windows/native_desktop_windows.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocaleSettings.useDeviceLocale();
  configureDependencies();
  final logger = AppLogger(NativeLogTransport());
  AppLogger.instance = logger;
  FlutterError.onError = (details) {
    logger.error(
      'Flutter error',
      source: 'flutter',
      error: details.exception,
      stackTrace: details.stack,
    );
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    logger.error(
      'Unhandled asynchronous error',
      source: 'dart',
      error: error,
      stackTrace: stack,
    );
    return false;
  };
  final runtime = DesktopRuntime();
  NativeDesktopWindows.installExitHandler(() async {
    logger.info('Window preparing to exit', source: 'lifecycle');
    await logger.flush();
    // Unmount WebViews while their engines/texture registrars are still alive.
    runApp(const SizedBox.shrink());
    await WidgetsBinding.instance.endOfFrame;
    await runtime.dispose();
  });
  final windows = getIt<DesktopWindows>();
  final context = await windows.getContext();
  String? startupUrl;
  Object? startupError;
  if (context['role'] != 'logs' && !kDebugMode) {
    try {
      startupUrl = await readStartupUrl();
    } catch (error) {
      startupError = error;
    }
  }
  logger.info(
    'Window started',
    source: 'startup',
    data: {
      'id': context['id'],
      'role': context['role'],
      'isMain': context['isMain'],
    },
  );
  runApp(
    ProviderScope(
      overrides: [
        appInfoProvider.overrideWithValue(getIt<AppInfo>()),
        desktopWindowsProvider.overrideWithValue(getIt<DesktopWindows>()),
      ],
      child: context['role'] == 'logs'
          ? MaterialApp(
              title: '译员同传 · 日志',
              theme: ThemeData(
                colorSchemeSeed: const Color(0xff3158ad),
                useMaterial3: true,
              ),
              home: LogViewerPage(logger: logger),
            )
          : TranslationProvider(
              child: InterpreterApp(
                startupUrl: startupUrl,
                startupError: startupError,
                onStart: runtime.start,
                onStartUrl: runtime.startUrl,
                onOpenLogs: () async {
                  await windows.openLogs();
                },
              ),
            ),
    ),
  );
  await runLogSmokeTest(logger, windows, context);
  await runWindowLifecycleSmokeTest(windows, logger, context);
}
