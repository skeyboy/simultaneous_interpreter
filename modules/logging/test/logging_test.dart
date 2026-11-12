import 'package:interpreter_localization/interpreter_localization.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_logging/interpreter_logging.dart';

class MemoryTransport implements LogTransport {
  final entries = <Map<String, Object?>>[];
  bool failNext = false;
  @override
  Future<void> append(Map<String, Object?> entry) async {
    if (failNext) {
      failNext = false;
      throw StateError('sink down');
    }
    entries.add({...entry, 'sequence': entries.length + 1, 'windowId': 7});
  }

  @override
  Future<List<Map<String, Object?>>> read({int afterSequence = 0}) async =>
      entries
          .where((entry) => (entry['sequence'] as int) > afterSequence)
          .toList();
}

class DelayedReadTransport extends MemoryTransport {
  Completer<List<Map<String, Object?>>>? pendingRead;
  final cursors = <int>[];

  @override
  Future<List<Map<String, Object?>>> read({int afterSequence = 0}) {
    cursors.add(afterSequence);
    return pendingRead?.future ?? super.read(afterSequence: afterSequence);
  }
}

void main() {
  setUp(() => LocaleSettings.setLocale(AppLocale.zhCn));
  tearDown(() => LocaleSettings.setLocale(AppLocale.en));
  testWidgets(
    'pause holds in-flight results until resume without losing logs',
    (tester) async {
      final transport = DelayedReadTransport();
      final logger = AppLogger(transport);
      logger.info('initial');
      await logger.flush();
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => TranslationProvider(child: child!),
          home: LogViewerPage(logger: logger),
        ),
      );
      await tester.pump();
      transport.pendingRead = Completer();
      logger.info('delayed-entry');
      await logger.flush();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('暂停'));
      transport.pendingRead!.complete([transport.entries.last]);
      await tester.pump();
      expect(
        find.textContaining('delayed-entry', findRichText: true),
        findsNothing,
      );
      transport.pendingRead = null;
      await tester.tap(find.text('继续'));
      await tester.pump();
      expect(
        find.textContaining('delayed-entry', findRichText: true),
        findsOneWidget,
      );
      expect(transport.cursors, [0, 1, 1]);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'ordered structured writes snapshot data and isolate transport errors',
    () async {
      final transport = MemoryTransport();
      final logger = AppLogger(transport);
      final data = {
        'items': [null, '中文'],
      };
      logger.info('first', source: 'test', data: data);
      data['items']!.add('changed');
      logger.error(
        'second',
        error: StateError('failure'),
        stackTrace: StackTrace.current,
      );
      await logger.flush();
      expect(transport.entries.map((entry) => entry['message']), [
        'first',
        'second',
      ]);
      expect(transport.entries.first['data'], '{"items":[null,"中文"]}');
      expect(transport.entries.last['stackTrace'], isNotEmpty);
      transport.failNext = true;
      logger.info('lost');
      logger.warning('continues');
      await logger.flush();
      expect(logger.failedWrites, 1);
      expect(transport.entries.last['message'], 'continues');
      expect(
        (await logger.read(afterSequence: 2)).single['message'],
        'continues',
      );
    },
  );
  test('bounds queued logs without throwing into the application', () async {
    final logger = AppLogger(MemoryTransport());
    for (var i = 0; i < 1002; i++) {
      logger.debug('line $i');
    }
    await logger.flush();
    expect(logger.droppedWrites, 2);
    expect((await logger.read()).length, 1000);
    expect(() => logger.write('invalid', 'message'), throwsArgumentError);
  });
  testWidgets(
    'viewer filters, clears its view and receives subsequent entries',
    (tester) async {
      final logger = AppLogger(MemoryTransport());
      logger.info('alpha', source: 'startup');
      logger.error('beta', source: 'bridge');
      await logger.flush();
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => TranslationProvider(child: child!),
          home: LogViewerPage(logger: logger),
        ),
      );
      await tester.pump();
      expect(find.textContaining('alpha', findRichText: true), findsOneWidget);
      expect(find.textContaining('beta', findRichText: true), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('log-search')), 'alpha');
      await tester.pump();
      expect(find.textContaining('beta', findRichText: true), findsNothing);
      await tester.enterText(find.byKey(const ValueKey('log-search')), '');
      await tester.tap(find.text('清空显示'));
      await tester.pump();
      expect(find.text('暂无匹配日志'), findsOneWidget);
      logger.info('new-log');
      await logger.flush();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      expect(
        find.textContaining('new-log', findRichText: true),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
