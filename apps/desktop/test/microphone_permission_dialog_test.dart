import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_localization/interpreter_localization.dart';
import 'package:interpreter_webview/src/microphone_permission_dialog.dart';

void main() {
  testWidgets('compact microphone dialog wraps copy and fits small windows', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(() => LocaleSettings.setLocale(AppLocale.en));
    // Use readable system fonts for the local preview instead of Ahem squares.
    await tester.runAsync(() async {
      final font = File('C:/Windows/Fonts/msyh.ttc');
      if (await font.exists()) {
        final loader = FontLoader('MicrophonePreview')
          ..addFont(
            Future.value(ByteData.sublistView(await font.readAsBytes())),
          );
        await loader.load();
        final iconFile = File(
          '${File(Platform.resolvedExecutable).parent.parent.parent.path}/material_fonts/MaterialIcons-Regular.otf',
        );
        if (await iconFile.exists()) {
          final icons = FontLoader('MaterialIcons')
            ..addFont(
              Future.value(ByteData.sublistView(await iconFile.readAsBytes())),
            );
          await icons.load();
        }
      }
    });
    const preview = ValueKey('permission-preview');
    final cases = [
      (AppLocale.zhCn, false, false, const Size(800, 600), 1.0, 'zh'),
      (AppLocale.en, false, false, const Size(800, 600), 1.0, 'en'),
      (AppLocale.zhCn, true, false, const Size(800, 600), 1.0, 'blocked'),
      (AppLocale.de, false, true, const Size(320, 480), 1.4, 'narrow'),
    ];
    for (final (locale, blocked, unknown, size, scale, name) in cases) {
      await tester.runAsync(() => LocaleSettings.setLocale(locale));
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            theme: ThemeData(
              useMaterial3: true,
              fontFamily: 'MicrophonePreview',
              colorSchemeSeed: const Color(0xff3158ad),
            ),
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: RepaintBoundary(
                  key: preview,
                  child: MicrophonePermissionDialog(
                    origin: name == 'narrow'
                        ? 'https://a-very-long-subdomain.microphone.example.com:8443'
                        : 'https://translate.example.com',
                    blocked: blocked,
                    unknownStatus: unknown,
                    onAllow: () {},
                    onDeny: () {},
                    onSettings: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: name);
      final card = find
          .descendant(of: find.byType(Dialog), matching: find.byType(Material))
          .first;
      expect(tester.getSize(card).width, lessThanOrEqualTo(420));
      expect(find.text(t.microphonePermission.openSettings), findsOneWidget);
      expect(
        find.text(t.microphonePermission.allow),
        blocked ? findsNothing : findsOneWidget,
      );
      if (name == 'zh') {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(t.microphonePermission.description),
        );
        final metrics = TextPainter(
          text: paragraph.text,
          textDirection: TextDirection.ltr,
          textScaler: paragraph.textScaler,
        )..layout(maxWidth: paragraph.size.width);
        expect(metrics.computeLineMetrics().length, inInclusiveRange(2, 3));
        metrics.dispose();
      }
      await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(preview),
        );
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File(
          '${Directory.current.path}/build/microphone-dialog-$name.png',
        );
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
  });
}
