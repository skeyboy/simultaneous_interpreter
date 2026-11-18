import 'dev/log_smoke_test.dart';
import 'platform/windows/native_shortcut_transport.dart';
import 'platform/windows/native_app_update.dart';
import 'dev/window_lifecycle_smoke_test.dart';

import 'dart:ui';

import 'package:interpreter_logging/interpreter_logging.dart';

import 'platform/windows/native_log_transport.dart';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interpreter_core/interpreter_core.dart';
import 'package:interpreter_interpretation/interpreter_interpretation.dart';
import 'package:interpreter_localization/interpreter_localization.dart';

import 'desktop_runtime.dart';
import 'web_runtime_host.dart';
import 'dev/web_runtime_smoke_test.dart';
import 'startup_page.dart';

import 'package:flutter/foundation.dart';

import '../di.dart';
import 'app.dart';
import 'close_confirmation.dart';
import 'global_window_drag.dart';
import 'dev/tray_close_smoke_test.dart';
import 'platform/windows/native_desktop_windows.dart';

Future<void> bootstrap([List<String> arguments = const []]) async {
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
  final webHost = WebRuntimeHost();
  var ownsWebHost = false;
  final closeConfirmation = CloseConfirmationController();
  installTrayCloseSmokeTest(closeConfirmation, arguments);
  NativeDesktopWindows.installExitHandler(() async {
    closeConfirmation.finish('cancel');
    logger.info('Window preparing to exit', source: 'lifecycle');
    await NativeShortcutTransport.instance.close();
    await NativeAppUpdate.instance.close();
    await logger.flush();
    // Unmount WebViews while their engines/texture registrars are still alive.
    runApp(const SizedBox.shrink());
    await WidgetsBinding.instance.endOfFrame;
    await runtime.dispose();
    if (ownsWebHost) await webHost.close();
  }, confirmClose: closeConfirmation.request);
  final windows = getIt<DesktopWindows>();
  final context = await windows.getContext();
  if (context['appTitle'] case final String title) {
    AppBranding.useWindowsTitle(title);
  }
  ownsWebHost = context['isMain'] == true;
  await NativeAppUpdate.instance.initialize(ownsWebHost);
  if (ownsWebHost) webHost.install();
  await runWebRuntimeSmokeTest(ownsWebHost);
  await NativeShortcutTransport.instance.initialize(context['isMain'] == true);
  String? startupUrl;
  Object? startupError;
  const debugStartup = String.fromEnvironment('DEBUG_STARTUP_URL');
  if (context['role'] != 'logs' && kDebugMode && debugStartup.isNotEmpty) {
    startupUrl = debugStartup;
  } else if (context['role'] != 'logs' &&
      (!kDebugMode || const bool.fromEnvironment('PACKAGED_APP'))) {
    try {
      startupUrl = await readStartupUrl();
    } catch (error) {
      startupError = error;
    }
  }
  Future<void> updateNativeLocale() async {
    try {
      await NativeDesktopWindows.updateLocalizedStrings();
    } catch (error) {
      logger.warning(
        'Could not update native localization',
        source: 'localization',
        data: '$error',
      );
    }
  }

  await updateNativeLocale();
  LocaleSettings.getLocaleStream().listen((_) => updateNativeLocale());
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
    GlobalWindowDrag(
      onStart: windows.startDragging,
      child: ProviderScope(
        overrides: [
          appInfoProvider.overrideWithValue(getIt<AppInfo>()),
          desktopWindowsProvider.overrideWithValue(getIt<DesktopWindows>()),
        ],
        child: context['role'] == 'logs'
            ? TranslationProvider(
                child: Builder(
                  builder: (context) => MaterialApp(
                    title: AppBranding.inText(t.logs.title, t.appTitle),
                    locale: TranslationProvider.of(context).flutterLocale,
                    supportedLocales: AppLocaleUtils.supportedLocales,
                    localizationsDelegates:
                        GlobalMaterialLocalizations.delegates,
                    theme: ThemeData(
                      brightness: Brightness.dark,
                      colorSchemeSeed: const Color(0xff3158ad),
                      useMaterial3: true,
                    ),
                    home: LogViewerPage(logger: logger),
                  ),
                ),
              )
            : TranslationProvider(
                child: InterpreterApp(
                  startupUrl: startupUrl,
                  startupError: startupError,
                  closeConfirmation: context['isMain'] == true
                      ? closeConfirmation
                      : null,
                  onStart: runtime.start,
                  onStartUrl: runtime.startUrl,
                  onOpenLogs: () async {
                    await windows.openLogs();
                  },
                ),
              ),
      ),
    ),
  );
  await runLogSmokeTest(logger, windows, context);
  await runWindowLifecycleSmokeTest(windows, logger, context);
}
