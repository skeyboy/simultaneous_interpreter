import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_localization/interpreter_localization.dart';
import 'package:simultaneous_interpreter/src/dev/developer_start_page.dart';
import 'package:simultaneous_interpreter/src/platform/windows/native_desktop_windows.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => LocaleSettings.setLocale(AppLocale.en));

  testWidgets('developer copy switches without losing entered directory', (
    tester,
  ) async {
    await LocaleSettings.setLocale(AppLocale.en);
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          home: DeveloperStartPage(onEnter: (_) {}, onLoadUrl: (_) {}),
        ),
      ),
    );
    expect(find.text('Developer mode'), findsOneWidget);
    final directory = find.byKey(const ValueKey('html-directory'));
    await tester.enterText(directory, r'C:\web-demo');
    await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.zhCn));
    await tester.pump();
    expect(find.text('开发模式'), findsOneWidget);
    expect(
      tester.widget<TextField>(directory).controller!.text,
      r'C:\web-demo',
    );
    await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.en));
    await tester.pump();
    expect(find.text('Developer mode'), findsOneWidget);
  });

  test('Web language changes retain the Windows product name', () async {
    AppBranding.useWindowsTitle('译员同传 Debug');
    const channel = MethodChannel('interpreter/windows');
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    for (final locale in [AppLocale.en, AppLocale.ru, AppLocale.zhCn]) {
      await LocaleSettings.setLocale(locale);
      await NativeDesktopWindows.updateLocalizedStrings();
      expect(calls.last.method, 'setLocalizedStrings');
      expect(calls.last.arguments, {
        'appTitle': '译员同传 Debug',
        'logsTitle': t.logs.title.replaceAll(t.appTitle, '译员同传 Debug'),
        'showMain': t.native.showMain,
        'exit': t.native.exit,
        'refreshPage': t.common.refreshPage,
      });
    }
    expect((calls.first.arguments as Map)['showMain'], 'Show main window');
    expect((calls.last.arguments as Map)['showMain'], '显示主窗口');
  });
}
