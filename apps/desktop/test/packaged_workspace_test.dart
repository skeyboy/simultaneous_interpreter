import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_windows/flutter_inappwebview_windows.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_core/interpreter_core.dart';
import 'package:interpreter_interpretation/interpreter_interpretation.dart';
import 'package:interpreter_localization/interpreter_localization.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_webview/interpreter_webview.dart';

class _Info implements AppInfo {
  @override
  String get name => 'test';
  @override
  String get platform => 'windows';
}

class _Windows implements DesktopWindows {
  int openedLogs = 0;
  @override
  Future<Map<String, Object?>> openLogs() async {
    openedLogs++;
    return {'id': 99};
  }

  @override
  Future<Map<String, Object?>> getState() async => {'alwaysOnTop': false};
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'packaged Debug has no debug chrome and opens logs from its page menu',
    (tester) async {
      if (const bool.fromEnvironment('PACKAGED_APP')) {
        expect(const InterpretationPage().showDebugChrome, false);
      }
      await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.en));
      WindowsInAppWebViewPlatform.registerWith();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      for (final name in [
        'com.pichillilorenzo/flutter_inappwebview_manager',
        'com.pichillilorenzo/custom_platform_view_42_events',
        'com.pichillilorenzo/custom_platform_view_42',
        'com.pichillilorenzo/flutter_inappwebview_42',
      ]) {
        messenger.setMockMethodCallHandler(MethodChannel(name), (call) async {
          if (call.method == 'createInAppWebView') return 42;
          if (call.method == 'canGoBack') return false;
          if (call.method == 'getUrl') return 'https://example.com/interpreter';
          return null;
        });
        addTearDown(
          () => messenger.setMockMethodCallHandler(MethodChannel(name), null),
        );
      }
      final windows = _Windows();
      final original = DesktopWebRuntime.contentUri;
      DesktopWebRuntime.contentUri = Uri.parse(
        'https://example.com/interpreter',
      );
      addTearDown(() => DesktopWebRuntime.contentUri = original);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appInfoProvider.overrideWithValue(_Info()),
            desktopWindowsProvider.overrideWithValue(windows),
          ],
          child: TranslationProvider(
            child: MaterialApp(
              home: InterpretationPage(
                showDebugChrome: false,
                registryFactory: (_, _) => BridgeRegistry(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.appBar, isNull);
      expect(scaffold.bottomNavigationBar, isNull);
      expect(find.byType(AppBar), findsNothing);
      expect(find.byType(AssetWebView), findsOneWidget);
      expect(
        tester.getSize(find.byType(AssetWebView)),
        tester.getSize(find.byType(Scaffold)),
      );
      expect(find.text('View logs'), findsNothing);
      final mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await mouse.down(const Offset(100, 100));
      await mouse.up();
      await tester.pumpAndSettle();
      expect(find.text('View logs'), findsOneWidget);
      await tester.tap(find.text('View logs'));
      await tester.pumpAndSettle();
      expect(windows.openedLogs, 1);
      expect(find.text('View logs'), findsNothing);
    },
  );
}
