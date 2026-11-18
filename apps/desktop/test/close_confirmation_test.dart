import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_localization/interpreter_localization.dart';
import 'package:simultaneous_interpreter/src/close_confirmation.dart';

void main() {
  setUp(() => LocaleSettings.setLocale(AppLocale.zhCn));
  tearDown(() => LocaleSettings.setLocale(AppLocale.en));
  setUp(() async {
    await LocaleSettings.setLocale(AppLocale.zhCn);
  });

  tearDown(() async {
    await LocaleSettings.setLocale(AppLocale.zhCn);
  });

  Future<CloseConfirmationController> mount(WidgetTester tester) async {
    final controller = CloseConfirmationController();
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          builder: controller.build,
          home: const Scaffold(body: Text('workspace')),
        ),
      ),
    );
    addTearDown(controller.dispose);
    return controller;
  }

  testWidgets('repeated requests share one dialog; Escape cancels', (
    tester,
  ) async {
    final controller = await mount(tester);
    final decision = controller.request();
    expect(identical(decision, controller.request()), isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(await decision, {'action': 'cancel', 'skipConfirmation': false});
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('workspace'), findsOneWidget);
  });

  testWidgets(
    'open dialog follows language changes and retains its selection',
    (tester) async {
      final controller = await mount(tester);
      final decision = controller.request();
      await tester.pumpAndSettle();
      expect(find.text('关闭${AppBranding.title}窗口？'), findsOneWidget);
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();

      await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.en));
      await tester.pumpAndSettle();
      for (final text in [
        'Close ${AppBranding.title} window?',
        "Minimizing to the system tray keeps the main window's page and local services running. Other windows are unaffected. Exiting the app closes all windows and stops local services.",
        "Don't ask again during this session",
        'Minimize to the system tray when closing the main window',
        'Cancel',
        'Exit app',
        'Minimize to tray',
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      expect(find.text('关闭${AppBranding.title}窗口？'), findsNothing);
      expect(
        tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
        isTrue,
      );

      await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.zhCn));
      await tester.pumpAndSettle();
      expect(find.text('关闭${AppBranding.title}窗口？'), findsOneWidget);
      expect(find.text('Cancel'), findsNothing);

      await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.en));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Minimize to tray'));
      await tester.tap(find.text('Minimize to tray'));
      await tester.pumpAndSettle();
      expect(await decision, {'action': 'hide', 'skipConfirmation': true});
    },
  );

  testWidgets('English dialog fits a small window and can be cancelled', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(480, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.en));
    final controller = await mount(tester);
    final decision = controller.request();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect((await decision)['action'], 'cancel');
  });

  for (final action in ['取消', '退出应用', '最小化到托盘']) {
    testWidgets('$action only remembers a tray decision', (tester) async {
      final controller = await mount(tester);
      final decision = controller.request();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
      expect(await decision, {
        'action': {'取消': 'cancel', '退出应用': 'exit', '最小化到托盘': 'hide'}[action],
        'skipConfirmation': action == '最小化到托盘',
      });
      final next = controller.request();
      await tester.pumpAndSettle();
      expect(
        tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
        isFalse,
      );
      controller.finish('cancel');
      await next;
      await tester.pumpAndSettle();
    });
  }

  testWidgets('small window wraps actions and blocks background clicks', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(480, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = await mount(tester);
    final decision = controller.request();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(controller.isOpen, isTrue);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect((await decision)['action'], 'cancel');
  });
}
