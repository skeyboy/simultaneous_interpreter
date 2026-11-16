import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_localization/interpreter_localization.dart';
import 'package:interpreter_webview/src/web_context_menu.dart';

void main() {
  testWidgets('Debug menu exposes log viewer independently of page history', (
    tester,
  ) async {
    await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.zhCn));
    addTearDown(() => LocaleSettings.setLocale(AppLocale.en));
    var logWindows = 0;
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          home: Scaffold(
            body: WebContextMenu(
              canGoBack: () async => false,
              onRefresh: () async {},
              onBack: () async {},
              onOpenLogs: () async {
                logWindows++;
              },
              child: const SizedBox.expand(
                child: ColoredBox(color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
    final mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await mouse.down(const Offset(100, 100));
    await mouse.up();
    await tester.pumpAndSettle();
    final entries = find.byWidgetPredicate((widget) => widget is PopupMenuItem);
    expect(entries, findsNWidgets(3));
    expect(find.text('查看日志'), findsOneWidget);
    expect(tester.widget<PopupMenuItem>(entries.at(1)).enabled, false);
    await tester.tap(find.text('查看日志'));
    await tester.pumpAndSettle();
    expect(logWindows, 1);
    expect(entries, findsNothing);
  });
  testWidgets(
    'disabled Release menu ignores pointer and programmatic triggers',
    (tester) async {
      final key = GlobalKey<WebContextMenuState>();
      var historyQueries = 0;
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            home: Scaffold(
              body: WebContextMenu(
                key: key,
                enabled: false,
                canGoBack: () async {
                  historyQueries++;
                  return true;
                },
                onRefresh: () async => fail('Release refresh invoked'),
                onBack: () async => fail('Release back invoked'),
                child: const SizedBox.expand(
                  child: ColoredBox(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      );
      final mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await mouse.down(const Offset(100, 100));
      await mouse.up();
      await tester.pumpAndSettle();
      await key.currentState!.showAt(const Offset(100, 100));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate((widget) => widget is PopupMenuItem),
        findsNothing,
      );
      expect(historyQueries, 0);
    },
  );
  testWidgets('an open menu follows history changes and ignores stale replies', (
    tester,
  ) async {
    final revision = ValueNotifier(0);
    addTearDown(revision.dispose);
    final pending = <Completer<bool>>[];
    var backCalls = 0;
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          home: Scaffold(
            body: WebContextMenu(
              historyChanges: revision,
              canGoBack: () {
                final reply = Completer<bool>();
                pending.add(reply);
                return reply.future;
              },
              onRefresh: () async {},
              onBack: () async {
                backCalls++;
              },
              child: const SizedBox.expand(
                child: ColoredBox(color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
    final mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await mouse.down(const Offset(780, 580));
    await mouse.up();
    await tester.pumpAndSettle();
    final entries = find.byWidgetPredicate((widget) => widget is PopupMenuItem);
    expect(entries, findsNWidgets(2));
    final back = entries.at(1);
    expect(tester.widget<PopupMenuItem>(back).enabled, false);
    revision.value++;
    pending[1].complete(false);
    await tester.pump();
    pending[0].complete(true);
    await tester.pump();
    expect(tester.widget<PopupMenuItem>(back).enabled, false);
    revision.value++;
    pending[2].complete(true);
    await tester.pumpAndSettle();
    expect(tester.widget<PopupMenuItem>(back).enabled, true);
    // A history change between displaying and selecting Back must be rechecked.
    await tester.tap(back);
    await tester.pumpAndSettle();
    pending[3].complete(false);
    await tester.pumpAndSettle();
    expect(backCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'history query failure keeps Back disabled and Escape closes the menu',
    (tester) async {
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            home: Scaffold(
              body: WebContextMenu(
                canGoBack: () async => throw StateError('history unavailable'),
                onRefresh: () async {},
                onBack: () async => fail('Disabled Back was invoked'),
                child: const SizedBox.expand(
                  child: ColoredBox(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      );
      final mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await mouse.down(const Offset(100, 100));
      await mouse.up();
      await tester.pumpAndSettle();
      final entries = find.byWidgetPredicate(
        (widget) => widget is PopupMenuItem,
      );
      expect(tester.widget<PopupMenuItem>(entries.at(1)).enabled, false);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(entries, findsNothing);
    },
  );
  testWidgets(
    'right-click exposes only refresh/back and disables unavailable history',
    (tester) async {
      await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.zhCn));
      addTearDown(() => LocaleSettings.setLocale(AppLocale.en));
      var refreshed = 0;
      var returned = 0;
      var canBack = false;
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            home: Scaffold(
              body: WebContextMenu(
                canGoBack: () async => canBack,
                onRefresh: () async {
                  refreshed++;
                },
                onBack: () async {
                  returned++;
                },
                child: const SizedBox.expand(
                  child: ColoredBox(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      );
      Future<void> open() async {
        final mouse = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
          buttons: kSecondaryMouseButton,
        );
        await mouse.down(const Offset(100, 100));
        await mouse.up();
        await tester.pumpAndSettle();
      }

      final menuItems = find.byWidgetPredicate(
        (widget) => widget is PopupMenuItem,
      );
      final backItem = find.ancestor(of: find.text('返回'), matching: menuItems);
      await open();
      expect(menuItems, findsNWidgets(2));
      expect(find.text('刷新'), findsOneWidget);
      expect(find.text('返回'), findsOneWidget);
      expect(tester.widget<PopupMenuItem>(backItem).enabled, false);
      await tester.tap(find.text('刷新'));
      await tester.pumpAndSettle();
      expect(refreshed, 1);
      expect(returned, 0);
      canBack = true;
      await open();
      expect(tester.widget<PopupMenuItem>(backItem).enabled, true);
      await tester.tap(find.text('返回'));
      await tester.pumpAndSettle();
      expect(returned, 1);
      await tester.tapAt(const Offset(100, 100));
      await tester.pumpAndSettle();
      expect(menuItems, findsNothing);
    },
  );
}
