import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_windows/flutter_inappwebview_windows.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_localization/interpreter_localization.dart';
import 'package:interpreter_logging/interpreter_logging.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_webview/interpreter_webview.dart';
import 'package:simultaneous_interpreter/src/platform/windows/native_log_transport.dart';

void main() {
  testWidgets(
    'console callbacks reach the log viewer through native transport',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1200, 1800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      WindowsInAppWebViewPlatform.registerWith();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final entries = <Map<String, Object?>>[];
      for (final name in [
        'com.pichillilorenzo/flutter_inappwebview_manager',
        'com.pichillilorenzo/custom_platform_view_42_events',
        'com.pichillilorenzo/custom_platform_view_42',
        'com.pichillilorenzo/flutter_inappwebview_42',
        'interpreter/windows',
      ]) {
        final channel = MethodChannel(name);
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'createInAppWebView') return 42;
          if (call.method == 'logs.append') {
            entries.add({
              ...Map<String, Object?>.from(call.arguments as Map),
              'sequence': entries.length + 1,
              'windowId': 7,
            });
          }
          if (call.method == 'logs.read') {
            return entries
                .where(
                  (entry) =>
                      (entry['sequence'] as int) > (call.arguments as int),
                )
                .toList();
          }
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      }
      final previousLogger = AppLogger.instance;
      final logger = AppLogger(NativeLogTransport());
      AppLogger.instance = logger;
      addTearDown(() => AppLogger.instance = previousLogger);
      final previousUri = DesktopWebRuntime.contentUri;
      DesktopWebRuntime.contentUri = null;
      addTearDown(() => DesktopWebRuntime.contentUri = previousUri);
      final registry = BridgeRegistry();
      addTearDown(registry.dispose);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => TranslationProvider(child: child!),
          home: Column(
            children: [
              Expanded(
                child: AssetWebView(registry: registry, errorText: 'failed'),
              ),
              Expanded(child: LogViewerPage(logger: logger)),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Real platform event decoding: console logs must work before bridge-ready.
      const sample = '"App vue onMounted first" true';
      for (var level = 0; level < 5; level++) {
        final done = Completer<void>();
        messenger.handlePlatformMessage(
          'com.pichillilorenzo/flutter_inappwebview_42',
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('onConsoleMessage', {
              'message': level == 1 ? sample : 'console-level-$level',
              'messageLevel': level,
            }),
          ),
          (_) => done.complete(),
        );
        await done.future;
      }
      await logger.flush();
      expect(entries.map((entry) => entry['level']), [
        'info',
        'info',
        'warning',
        'error',
        'debug',
      ]);
      expect(entries[1]['message'], sample);
      expect(
        entries.every((entry) => entry['source'] == 'webview.console'),
        isTrue,
      );
      expect(jsonDecode(entries[1]['data'] as String), {
        'webViewId': 42,
        'consoleLevel': 1,
      });
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(find.textContaining(sample, findRichText: true), findsOneWidget);
      expect(
        find.textContaining('[webview.console]', findRichText: true),
        findsWidgets,
      );
      await tester.enterText(
        find.byKey(const ValueKey('log-search')),
        'console-level-3',
      );
      await tester.pump();
      expect(find.textContaining(sample, findRichText: true), findsNothing);
      expect(
        find.textContaining('[error] [webview.console]', findRichText: true),
        findsOneWidget,
      );

      // Reopening the viewer reads the retained history through the same transport.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => TranslationProvider(child: child!),
          home: LogViewerPage(logger: logger),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining(sample, findRichText: true), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    },
  );
}
