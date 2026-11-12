import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_webview/interpreter_webview.dart';
import 'package:simultaneous_interpreter/src/global_window_drag.dart';

void main() {
  testWidgets(
    'background drags once while controls, scrolling and WebViews keep input',
    (tester) async {
      var drags = 0;
      await tester.pumpWidget(
        GlobalWindowDrag(
          onStart: () async {
            drags++;
          },
          child: MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  Container(
                    key: const ValueKey('background'),
                    height: 70,
                    color: Colors.white,
                  ),
                  FilledButton(
                    key: const ValueKey('button'),
                    onPressed: () {},
                    child: const Text('Button'),
                  ),
                  const TextField(key: ValueKey('input')),
                  SizedBox(
                    height: 100,
                    child: ListView(
                      key: const ValueKey('scroll'),
                      children: const [SizedBox(height: 500)],
                    ),
                  ),
                  const MetaData(
                    metaData: AssetWebView.windowDragMetadata,
                    behavior: HitTestBehavior.opaque,
                    child: SizedBox(
                      key: ValueKey('web'),
                      height: 70,
                      width: double.infinity,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      Future<void> drag(String key) async {
        final gesture = await tester.startGesture(
          tester.getCenter(find.byKey(ValueKey(key))),
          kind: PointerDeviceKind.mouse,
        );
        await gesture.moveBy(const Offset(25, 0));
        await gesture.moveBy(const Offset(25, 0));
        await gesture.up();
        await tester.pump();
      }

      await drag('background');
      expect(drags, 1);
      for (final key in ['button', 'input', 'scroll', 'web']) {
        await drag(key);
        expect(drags, 1, reason: key);
      }
      await tester.tap(find.byKey(const ValueKey('background')));
      expect(drags, 1);
    },
  );
}
