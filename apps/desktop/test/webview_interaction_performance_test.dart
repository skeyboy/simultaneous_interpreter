import 'package:flutter/material.dart';
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_inappwebview_windows/src/in_app_webview/custom_platform_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Repeated clicks do not resize or reposition the capture surface',
    (tester) async {
      final calls = <String>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        const MethodChannel('com.pichillilorenzo/flutter_inappwebview_manager'),
        (call) async => call.method == 'createInAppWebView' ? 42 : null,
      );
      messenger.setMockMethodCallHandler(
        const MethodChannel(
          'com.pichillilorenzo/custom_platform_view_42_events',
        ),
        (call) async => null,
      );
      messenger.setMockMethodCallHandler(
        const MethodChannel('com.pichillilorenzo/custom_platform_view_42'),
        (call) async {
          calls.add(call.method);
          return null;
        },
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: SizedBox(width: 400, height: 300, child: CustomPlatformView()),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls.where((c) => c == 'setSize').length, 1);
      expect(calls.where((c) => c == 'setPosition').length, 1);
      calls.clear();
      for (var i = 0; i < 100; i++) {
        await tester.tap(
          find.byType(CustomPlatformView),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
      }
      expect(calls.where((c) => c == 'setSize' || c == 'setPosition'), isEmpty);
      expect(calls.where((c) => c == 'setPointerButton').length, 200);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
