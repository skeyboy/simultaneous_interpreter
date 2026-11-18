import 'package:interpreter_logging/logging.dart';

import 'dart:io';

import 'package:flutter/foundation.dart';

import 'dev/developer_start_page.dart';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:interpreter_localization/interpreter_localization.dart';

import '../router.dart';
import 'close_confirmation.dart';

class InterpreterApp extends StatefulWidget {
  const InterpreterApp({
    super.key,
    this.startupError,
    this.onStart,
    this.onStartUrl,
    this.startupUrl,
    this.onOpenLogs,
    this.closeConfirmation,
  });
  final CloseConfirmationController? closeConfirmation;
  final Future<void> Function()? onOpenLogs;
  final Object? startupError;
  final Future<void> Function(String? folder)? onStart;
  final Future<void> Function(String url)? onStartUrl;
  final String? startupUrl;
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
    if (widget.startupUrl != null) {
      entered = true;
      _start(null, url: widget.startupUrl);
    } else if (entered && widget.onStart != null) {
      _start(null);
    }
  }

  Future<void> _start(String? folder, {String? url}) async {
    if (starting) return;
    setState(() {
      starting = true;
      startupError = widget.startupError;
    });
    try {
      if (widget.startupError == null) {
        if (url == null) {
          await widget.onStart?.call(folder);
        } else {
          await widget.onStartUrl?.call(url);
        }
      }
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
    final baseTheme = ThemeData(
      brightness: Brightness.dark,
      colorSchemeSeed: const Color(0xff3158ad),
      useMaterial3: true,
    );
    final scheme = baseTheme.colorScheme;
    final theme = baseTheme.copyWith(
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          final alpha = states.contains(WidgetState.dragged)
              ? 0.72
              : states.contains(WidgetState.hovered)
              ? 0.54
              : 0.38;
          return scheme.onSurface.withValues(alpha: alpha);
        }),
        // The track belongs to its scrollable surface, not the app canvas.
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.hovered) ||
                  states.contains(WidgetState.dragged)
              ? scheme.onSurface.withValues(alpha: 0.06)
              : Colors.transparent,
        ),
        trackBorderColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    );
    if (!entered) {
      return MaterialApp(
        builder: widget.closeConfirmation?.build,
        locale: TranslationProvider.of(context).flutterLocale,
        supportedLocales: AppLocaleUtils.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        title: AppBranding.title,
        theme: theme,
        home: DeveloperStartPage(
          onEnter: _start,
          onLoadUrl: widget.onStartUrl == null
              ? null
              : (url) => _start(null, url: url),
          onOpenLogs: widget.onOpenLogs == null ? null : _openLogs,
          busy: starting,
          errorText: startupError?.toString(),
        ),
      );
    }
    if (starting) {
      return MaterialApp(
        builder: widget.closeConfirmation?.build,
        locale: TranslationProvider.of(context).flutterLocale,
        supportedLocales: AppLocaleUtils.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: theme,
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    if (startupError != null) {
      return MaterialApp(
        builder: widget.closeConfirmation?.build,
        locale: TranslationProvider.of(context).flutterLocale,
        supportedLocales: AppLocaleUtils.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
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
      builder: widget.closeConfirmation?.build,
      title: AppBranding.title,
      theme: theme,
      locale: TranslationProvider.of(context).flutterLocale,
      supportedLocales: AppLocaleUtils.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router.config(),
    );
  }
}
