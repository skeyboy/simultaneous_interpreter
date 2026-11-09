import 'package:interpreter_logging/logging.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'dev/developer_start_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:interpreter_localization/interpreter_localization.dart';
import '../router.dart';

class InterpreterApp extends StatefulWidget {
  const InterpreterApp({
    super.key,
    this.startupError,
    this.onStart,
    this.onOpenLogs,
  });
  final Future<void> Function()? onOpenLogs;
  final Object? startupError;
  final Future<void> Function(String? folder)? onStart;
  @override
  State<InterpreterApp> createState() => _InterpreterAppState();
}

class _InterpreterAppState extends State<InterpreterApp> {
  final router = AppRouter();
  bool entered =
      !kDebugMode ||
      const bool.fromEnvironment('SKIP_DEV_PAGE') ||
      const bool.fromEnvironment('WINDOW_SMOKE_TEST');
  bool starting = false;
  Object? startupError;
  @override
  void initState() {
    super.initState();
    startupError = widget.startupError;
    if (entered && widget.onStart != null) _start(null);
  }

  Future<void> _start(String? folder) async {
    if (starting) return;
    setState(() {
      starting = true;
      startupError = widget.startupError;
    });
    try {
      if (widget.startupError == null) await widget.onStart?.call(folder);
      if (!mounted) return;
      setState(() {
        entered = true;
        starting = false;
      });
    } catch (error, stack) {
      AppLogger.instance.error(
        'Application startup failed',
        source: 'startup',
        error: error,
        stackTrace: stack,
      );
      if (!mounted) return;
      setState(() {
        startupError = error;
        starting = false;
      });
    }
  }

  Future<void> _openLogs() async {
    try {
      await widget.onOpenLogs?.call();
    } catch (error) {
      if (mounted) setState(() => startupError = error);
    }
  }

  @override
  void dispose() {
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = Translations.of(context);
    final theme = ThemeData(
      colorSchemeSeed: const Color(0xff3158ad),
      useMaterial3: true,
    );
    if (!entered) {
      return MaterialApp(
        title: strings.appTitle,
        theme: theme,
        home: DeveloperStartPage(
          onEnter: _start,
          onOpenLogs: widget.onOpenLogs == null ? null : _openLogs,
          busy: starting,
          errorText: startupError?.toString(),
        ),
      );
    }
    if (starting) {
      return MaterialApp(
        theme: theme,
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    if (startupError != null) {
      return MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Center(
            child: Text(
              Platform.isWindows ? strings.startupError : strings.unsupported,
            ),
          ),
        ),
      );
    }
    return MaterialApp.router(
      title: strings.appTitle,
      theme: theme,
      locale: TranslationProvider.of(context).flutterLocale,
      supportedLocales: AppLocaleUtils.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router.config(),
    );
  }
}
