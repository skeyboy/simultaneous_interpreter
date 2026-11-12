import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_localization/interpreter_localization.dart';
import 'package:simultaneous_interpreter/src/app.dart';
import 'package:simultaneous_interpreter/src/dev/developer_start_page.dart';

void main() {
  setUp(() => LocaleSettings.setLocale(AppLocale.zhCn));
  tearDown(() => LocaleSettings.setLocale(AppLocale.en));
  testWidgets(
    'packaged URL uses the manual URL callback before showing the page',
    (tester) async {
      final pending = Completer<void>();
      var localCalls = 0;
      final addresses = <String>[];
      await tester.pumpWidget(
        TranslationProvider(
          child: InterpreterApp(
            startupUrl: 'https://translate-dev.pnuts.ai/interpreter',
            onStart: (_) async {
              localCalls++;
            },
            onStartUrl: (url) {
              addresses.add(url);
              return pending.future;
            },
          ),
        ),
      );
      expect(addresses, ['https://translate-dev.pnuts.ai/interpreter']);
      expect(localCalls, 0);
      expect(find.byType(DeveloperStartPage), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      pending.completeError(StateError('URL startup failed'));
      await tester.pumpAndSettle();
      expect(localCalls, 0);
      expect(find.byType(DeveloperStartPage), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('URL input validates before loading and submits on enter', (
    tester,
  ) async {
    final addresses = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => TranslationProvider(child: child!),
        home: DeveloperStartPage(onEnter: (_) {}, onLoadUrl: addresses.add),
      ),
    );
    final field = find.byKey(const ValueKey('web-url'));
    final button = find.byKey(const ValueKey('load-web-url'));
    for (final invalid in ['', 'example.com', 'file:///C:/index.html']) {
      await tester.enterText(field, invalid);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(addresses, isEmpty);
      expect(find.textContaining('请输入有效的 HTTP/HTTPS'), findsOneWidget);
    }
    await tester.enterText(field, '  http://localhost:5173/app?q=中文#part  ');
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();
    expect(addresses, ['http://localhost:5173/app?q=中文#part']);
    expect(find.textContaining('请输入有效的 HTTP/HTTPS'), findsNothing);
  });

  testWidgets('URL startup bypasses local startup and remains retryable', (
    tester,
  ) async {
    final pending = Completer<void>();
    var localCalls = 0;
    var urlCalls = 0;
    String? selected;
    await tester.pumpWidget(
      TranslationProvider(
        child: InterpreterApp(
          onStart: (_) async {
            localCalls++;
          },
          onStartUrl: (address) {
            urlCalls++;
            selected = address;
            return pending.future;
          },
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('web-url')),
      ' https://example.com/app?a=1#page ',
    );
    final button = find.byKey(const ValueKey('load-web-url'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    expect(selected, 'https://example.com/app?a=1#page');
    expect(urlCalls, 1);
    expect(localCalls, 0);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('web-url')))
          .enabled,
      false,
    );
    pending.completeError(StateError('URL startup failed'));
    await tester.pumpAndSettle();
    expect(find.textContaining('URL startup failed'), findsOneWidget);
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('web-url')))
          .controller!
          .text
          .trim(),
      selected,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'debug gate precedes app startup and enters the normal startup branch',
    (tester) async {
      await tester.pumpWidget(
        TranslationProvider(
          child: InterpreterApp(
            startupError: StateError('test startup failure'),
          ),
        ),
      );
      expect(find.text('开发模式'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.dark,
      );
      expect(find.byKey(const ValueKey('enter-business-app')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('enter-business-app')));
      await tester.pumpAndSettle();
      expect(find.text('开发模式'), findsNothing);
      expect(find.byType(Scaffold), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.dark,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'dev page passes the HTML directory and keeps startup failures retryable',
    (tester) async {
      final pending = Completer<void>();
      var calls = 0;
      String? selected;
      await tester.pumpWidget(
        TranslationProvider(
          child: InterpreterApp(
            onStart: (folder) {
              calls++;
              selected = folder;
              return pending.future;
            },
          ),
        ),
      );
      expect(calls, 0);
      await tester.enterText(
        find.byKey(const ValueKey('html-directory')),
        r'C:\web-demo',
      );
      await tester.tap(find.byKey(const ValueKey('enter-business-app')));
      await tester.pump();
      expect(calls, 1);
      expect(selected, r'C:\web-demo');
      expect(find.text('正在启动…'), findsOneWidget);
      pending.completeError(ArgumentError('bad directory'));
      await tester.pumpAndSettle();
      expect(find.text('开发模式'), findsOneWidget);
      expect(
        find.textContaining('bad directory', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('启动服务并进入应用'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
