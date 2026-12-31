import 'package:flutter/services.dart';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_app_update/interpreter_app_update.dart';
import 'package:interpreter_webview/interpreter_webview.dart';
import 'package:simultaneous_interpreter/src/platform/windows/native_app_update.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('release builds isolate environments at the same executable path', () {
    WindowsUpdatePlatform platform(String environment) => WindowsUpdatePlatform(
      {'appMode': 'release', 'updateEnvironment': environment},
    );
    final prod = platform('production');
    final dev = platform('development');
    expect(prod.info['updateChannel'], 'stable');
    expect(dev.info['updateChannel'], 'stable-development');
    expect(dev.storageKey('C:/app.exe'), isNot(prod.storageKey('C:/app.exe')));
    expect(prod.storageKey('c:/APP.exe'), prod.storageKey('C:/app.exe'));
  });
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() {
    messenger.setMockMethodCallHandler(NativeAppUpdate.channel, null);
    DesktopWebRuntime.contentUri = null;
  });
  test('replayed download immediately publishes the current progress to the new document', () async {
    messenger.setMockMethodCallHandler(
      NativeAppUpdate.channel,
      (call) async => {
        'taskId': 'existing',
        'state': 'downloading',
        'progress': 37.0,
        'revision': 8,
        'key': '2.3.2',
      },
    );
    final messages = <String, dynamic>{};
    final bridge = NativeAppUpdate();
    bridge.setSession(
      WebBridgeSession(({required key, dynamic data}) async {
        messages[key] = data;
        return null;
      }),
    );
    await bridge.update({
      'url': 'https://cdn.pnutsai.com/setup.exe',
      'key': '2.3.2',
    });
    expect(messages['appUpdateStatus']['taskId'], 'existing');
    expect(messages['apkDownloadProgress']['progress'], 37.0);
    expect(messages['apkDownloadProgress']['revision'], 8);
  });
  test('HTTP test page forwards the existing url/key request without an update origin whitelist', () async {
    DesktopWebRuntime.contentUri = Uri.parse(
      'http://192.168.0.15:8081/interpreter',
    );
    DesktopWebRuntime.isBundledBusiness = false;
    Object? received;
    messenger.setMockMethodCallHandler(NativeAppUpdate.channel, (call) async {
      expect(call.method, 'call');
      received = call.arguments;
      return {'taskId': 'test', 'state': 'queued'};
    });
    final input = {
      'url': 'https://cdn.pnutsai.com/download/app/interpreter-pnuts.exe',
      'key': '2.3.2',
    };
    final result = await NativeAppUpdate().update(input);
    expect(received, input);
    expect(result, containsPair('state', 'queued'));
  });
  test('download errors are returned with their actual code', () async {
    messenger.setMockMethodCallHandler(NativeAppUpdate.channel, (call) async {
      throw PlatformException(code: 'DOWNLOAD_HTTP_ERROR', message: 'HTTP 404');
    });
    await expectLater(
      NativeAppUpdate().update({
        'url': 'https://cdn.pnutsai.com/missing.exe',
        'key': '2.3.2',
      }),
      throwsA(
        isA<UpdateFault>().having(
          (error) => error.code,
          'code',
          'DOWNLOAD_HTTP_ERROR',
        ),
      ),
    );
  });
  test(
    'a previous microphone permission grant does not block installation',
    () async {
      final document = Object();
      DesktopWebRuntime.updateMediaDocuments.add(document);
      addTearDown(
        () => DesktopWebRuntime.updateMediaDocuments.remove(document),
      );
      messenger.setMockMethodCallHandler(NativeAppUpdate.channel, (call) async {
        expect(call.method, 'busy');
        return false;
      });
      expect(await WindowsUpdatePlatform({}).isBusy(), false);
    },
  );
  test('helper readiness is polled asynchronously and signatures stay disabled by default', () async {
    var polls = 0;
    Object? handoff;
    messenger.setMockMethodCallHandler(NativeAppUpdate.channel, (call) async {
      if (call.method == 'handoff') {
        handoff = call.arguments;
        return null;
      }
      if (call.method == 'handoffStatus') return ++polls == 3;
      fail('Unexpected operation: ${call.method}');
    });
    final platform = WindowsUpdatePlatform({
      'installationMode': 'installed',
      'helperAvailable': true,
    });
    await platform.handoff(
      file: File('C:/test/setup.exe'),
      task: {'sha256': '0' * 64, 'taskId': 'test'},
      directory: Directory('C:/test'),
    );
    expect(polls, 3);
    expect(
      handoff,
      isA<Map>().having(
        (data) => data['verifySignature'],
        'verifySignature',
        false,
      ),
    );
  });
  test(
    'helper early exit preserves the real error and cancels pending handoff',
    () async {
      var cancelled = false;
      messenger.setMockMethodCallHandler(NativeAppUpdate.channel, (call) async {
        if (call.method == 'handoff') return null;
        if (call.method == 'handoffStatus') {
          throw PlatformException(code: 'HELPER_EXITED', message: 'exit 2');
        }
        if (call.method == 'installationStatus') return 'idle';
        if (call.method == 'cancelHandoff') {
          cancelled = true;
          return null;
        }
        fail('Unexpected operation: ${call.method}');
      });
      final platform = WindowsUpdatePlatform({
        'installationMode': 'installed',
        'helperAvailable': true,
      });
      await expectLater(
        platform.handoff(
          file: File('C:/test/setup.exe'),
          task: {'sha256': '0' * 64, 'taskId': 'test'},
          directory: Directory('C:/test'),
        ),
        throwsA(
          isA<UpdateFault>().having(
            (fault) => fault.code,
            'code',
            'HELPER_EXITED',
          ),
        ),
      );
      expect(cancelled, true);
    },
  );
}
