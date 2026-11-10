import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_windows/flutter_inappwebview_windows.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_webview/interpreter_webview.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'failed main documents stay closed until a successful navigation',
    (tester) async {
      WindowsInAppWebViewPlatform.registerWith();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final scripts = <String>[];
      for (final name in [
        'com.pichillilorenzo/flutter_inappwebview_manager',
        'com.pichillilorenzo/custom_platform_view_42_events',
        'com.pichillilorenzo/custom_platform_view_42',
        'com.pichillilorenzo/flutter_inappwebview_42',
      ]) {
        messenger.setMockMethodCallHandler(MethodChannel(name), (call) async {
          if (call.method == 'evaluateJavascript')
            scripts.add((call.arguments as Map)['source'] as String);
          return call.method == 'createInAppWebView' ? 42 : null;
        });
        addTearDown(
          () => messenger.setMockMethodCallHandler(MethodChannel(name), null),
        );
      }
      Future<void> event(String method, Map<String, Object?> arguments) async {
        final done = Completer<void>();
        messenger.handlePlatformMessage(
          'com.pichillilorenzo/flutter_inappwebview_42',
          const StandardMethodCodec().encodeMethodCall(
            MethodCall(method, arguments),
          ),
          (_) => done.complete(),
        );
        await done.future;
        await tester.pump();
      }

      final registry = BridgeRegistry()
        ..registerCallback('echoBridge', (params) => params);
      addTearDown(registry.dispose);
      WebBridgeSession? session;
      final delivered = <WebBridgeSession?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: AssetWebView(
            registry: registry,
            errorText: 'load failed',
            onSessionChanged: (value) {
              session = value;
              delivered.add(value);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      const page = {'url': 'http://127.0.0.1/index.html'};
      await event('onLoadStart', page);
      await event('onLoadStop', page);
      expect(session, isNotNull);
      final old = session!;
      await session!.sendToJs(
        key: 'native.test',
        data: {
          'text': "中文 '",
          'items': [null, true],
        },
      );
      expect(scripts.single, contains("new CustomEvent('receiveFlutter'"));
      expect(scripts.single, contains('"key":"native.test"'));
      expect(scripts.single, contains('"items":[null,true]'));
      expect(scripts.single, isNot(contains('interpreterBridge.receive')));
      await event('onLoadStop', page);
      expect(identical(session!, old), true);
      final notifications = delivered.length;
      registry.registerCallback('temporary', (_) => null);
      registry.unregister('temporary');
      await tester.pump();
      expect(delivered.length, notifications + 1);
      expect(identical(session!, old), true);
      await event('onReceivedHttpError', {
        'request': {...page, 'isForMainFrame': false},
        'errorResponse': {'statusCode': 404},
      });
      expect(session, isNotNull);
      await event('onReceivedHttpError', {
        'request': {...page, 'isForMainFrame': true},
        'errorResponse': {'statusCode': 500},
      });
      expect(session, null);
      expect(find.text('load failed'), findsOneWidget);
      await expectLater(
        old.sendToJs(key: 'stale', data: null),
        throwsStateError,
      );
      await event('onLoadStop', page);
      expect(session, null);
      await event('onLoadStart', page);
      expect(find.text('load failed'), findsNothing);
      await event('onLoadStop', page);
      expect(session, isNotNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}
