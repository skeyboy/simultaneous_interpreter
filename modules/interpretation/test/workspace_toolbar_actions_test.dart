import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_interpretation/src/presentation/workspace_toolbar_actions.dart';

void main() {
  testWidgets(
    'window metrics only rebuild responsive toolbar, not page content',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 600);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var pageBuilds = 0;
      var contentBuilds = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              pageBuilds++;
              return Column(
                children: [
                  const WorkspaceToolbarActions(children: [Text('toolbar')]),
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        contentBuilds++;
                        return const ColoredBox(color: Colors.black);
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      );
      for (var width = 801; width <= 900; width++) {
        tester.view.physicalSize = Size(width.toDouble(), 600);
        await tester.pump();
      }
      expect(pageBuilds, 1);
      expect(contentBuilds, 1);
      expect(find.text('toolbar'), findsOneWidget);
      tester.view.physicalSize = const Size(639, 600);
      await tester.pump();
      expect(find.text('toolbar'), findsNothing);
      expect(pageBuilds, 1);
      expect(contentBuilds, 1);
      tester.view.physicalSize = const Size(800, 600);
      await tester.pump();
      expect(find.text('toolbar'), findsOneWidget);
      expect(contentBuilds, 1);
    },
  );
}
