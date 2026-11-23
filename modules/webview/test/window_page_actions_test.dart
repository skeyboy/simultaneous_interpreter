import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_webview/src/window_page_actions.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final availability = <bool>[];
  setUp(() {
    availability.clear();
    messenger.setMockMethodCallHandler(WindowPageActions.channel, (call) async {
      if (call.method == 'setRefreshEnabled')
        availability.add(call.arguments as bool);
      return null;
    });
  });
  tearDown(
    () => messenger.setMockMethodCallHandler(WindowPageActions.channel, null),
  );

  Future<void> nativeRefresh() async {
    final done = Completer<void>();
    messenger.handlePlatformMessage(
      WindowPageActions.channel.name,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('refreshPage'),
      ),
      (_) => done.complete(),
    );
    await done.future;
  }

  test('native refresh waits for a page and stops after disposal', () async {
    var refreshes = 0;
    final actions = WindowPageActions(() async {
      refreshes++;
    })..attach();
    await nativeRefresh();
    expect(refreshes, 0);
    await actions.setEnabled(true);
    await nativeRefresh();
    expect(refreshes, 1);
    actions.dispose();
    await nativeRefresh();
    expect(refreshes, 1);
    expect(availability, [true, false]);
  });

  test('overlapping native requests share one pending refresh', () async {
    var refreshes = 0;
    final pending = Completer<void>();
    final actions = WindowPageActions(() {
      refreshes++;
      return pending.future;
    })..attach();
    await actions.setEnabled(true);
    final first = nativeRefresh();
    await Future<void>.delayed(Duration.zero);
    await nativeRefresh();
    expect(refreshes, 1);
    pending.complete();
    await first;
    await nativeRefresh();
    expect(refreshes, 2);
    actions.dispose();
  });
}
