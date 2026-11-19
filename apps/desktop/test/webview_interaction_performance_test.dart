import 'package:flutter/material.dart';

import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_inappwebview_windows/src/in_app_webview/custom_platform_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Live resize keeps only the latest pending native size', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final sizes = <List<Object?>>[];
    Completer<void>? blocked;
    for (final name in [
      'com.pichillilorenzo/flutter_inappwebview_manager',
      'com.pichillilorenzo/custom_platform_view_42_events',
      'com.pichillilorenzo/custom_platform_view_42',
    ]) {
      messenger.setMockMethodCallHandler(MethodChannel(name), (call) async {
        if (call.method == 'createInAppWebView') return 42;
        if (call.method == 'setSize') {
          sizes.add(List<Object?>.from(call.arguments as List));
          await blocked?.future;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(MethodChannel(name), null),
      );
    }
    Future<void> resize(double width) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: width,
              height: 240,
              child: const CustomPlatformView(),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    await resize(300);
    await tester.pumpAndSettle();
    sizes.clear();
    blocked = Completer<void>();
    await resize(301);
    for (var width = 302; width <= 400; width++) {
      await resize(width.toDouble());
    }
    expect(sizes, hasLength(1), reason: 'No backlog of obsolete WebView sizes');
    blocked.complete();
    await tester.pumpAndSettle();
    expect(sizes, hasLength(2));
    expect(sizes.last.take(2).toList(), [400.0, 240.0]);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
  testWidgets(
    'Mouse clicks carry their own position without requiring a preceding hover',
    (tester) async {
      final calls = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      for (final name in [
        'com.pichillilorenzo/flutter_inappwebview_manager',
        'com.pichillilorenzo/custom_platform_view_42_events',
        'com.pichillilorenzo/custom_platform_view_42',
      ]) {
        messenger.setMockMethodCallHandler(MethodChannel(name), (call) async {
          if (call.method == 'createInAppWebView') return 42;
          calls.add(call);
          return null;
        });
        addTearDown(
          () => messenger.setMockMethodCallHandler(MethodChannel(name), null),
        );
      }
      await tester.pumpWidget(
        const MaterialApp(
          home: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 400,
              height: 300,
              child: CustomPlatformView(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      calls.clear();
      // A rapid click may arrive after focus/modal transitions without hover.
      await tester.sendEventToBinding(
        const PointerDownEvent(
          pointer: 1,
          kind: PointerDeviceKind.mouse,
          buttons: 1,
          position: Offset(40, 50),
        ),
      );
      await tester.sendEventToBinding(
        const PointerUpEvent(
          pointer: 1,
          kind: PointerDeviceKind.mouse,
          position: Offset(42, 52),
        ),
      );
      await tester.sendEventToBinding(
        const PointerDownEvent(
          pointer: 2,
          kind: PointerDeviceKind.mouse,
          buttons: 1,
          position: Offset(180, 150),
        ),
      );
      await tester.sendEventToBinding(
        const PointerUpEvent(
          pointer: 2,
          kind: PointerDeviceKind.mouse,
          position: Offset(180, 150),
        ),
      );
      await tester.pump();
      final buttons = calls
          .where((call) => call.method == 'setPointerButton')
          .toList();
      expect(buttons.map((call) => call.arguments), [
        {
          'button': PointerButton.primary.index,
          'isDown': true,
          'x': 40.0,
          'y': 50.0,
        },
        {
          'button': PointerButton.primary.index,
          'isDown': false,
          'x': 42.0,
          'y': 52.0,
        },
        {
          'button': PointerButton.primary.index,
          'isDown': true,
          'x': 180.0,
          'y': 150.0,
        },
        {
          'button': PointerButton.primary.index,
          'isDown': false,
          'x': 180.0,
          'y': 150.0,
        },
      ]);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
  testWidgets(
    'A later focus selection is not overridden by a delayed WebView retry',
    (tester) async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      for (final name in [
        'com.pichillilorenzo/flutter_inappwebview_manager',
        'com.pichillilorenzo/custom_platform_view_42_events',
        'com.pichillilorenzo/custom_platform_view_42',
      ]) {
        messenger.setMockMethodCallHandler(
          MethodChannel(name),
          (call) async => call.method == 'createInAppWebView' ? 42 : null,
        );
        addTearDown(
          () => messenger.setMockMethodCallHandler(MethodChannel(name), null),
        );
      }
      final otherFocus = FocusNode();
      addTearDown(otherFocus.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Column(
            children: [
              Focus(focusNode: otherFocus, child: const SizedBox(height: 40)),
              const SizedBox(
                width: 400,
                height: 300,
                child: CustomPlatformView(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      otherFocus.requestFocus();
      await tester.pump();
      await tester.tap(
        find.byType(CustomPlatformView),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      expect(otherFocus.hasFocus, isFalse);
      otherFocus.requestFocus();
      await tester.pump();
      expect(otherFocus.hasFocus, isTrue);
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        otherFocus.hasFocus,
        isTrue,
        reason:
            'The latest focus selection must survive an earlier WebView click',
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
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
