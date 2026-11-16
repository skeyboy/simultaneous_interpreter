import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../web_runtime_host.dart';

/// Exercises real platform-channel forwarding, shared listeners and DPAPI.
Future<void> runWebRuntimeSmokeTest(bool isMain) async {
  if (!kDebugMode ||
      !isMain ||
      !const bool.fromEnvironment('WEB_RUNTIME_SMOKE_TEST')) {
    return;
  }
  final directory = await Directory.systemTemp.createTemp('si-runtime-smoke-');
  final profile = 'smoke-${DateTime.now().microsecondsSinceEpoch}';
  final storage = Directory(
    '${Platform.environment['LOCALAPPDATA']}/SimultaneousInterpreter/runtime/debug/$profile',
  );
  final client = HttpClient()..findProxy = (_) => 'DIRECT';
  try {
    await File('${directory.path}/index.html')
        .writeAsString('<html><head></head><body>runtime-test</body></html>');
    final args = {
      'directory': directory.path,
      'business': true,
      'profile': profile,
    };
    final first = await WebRuntimeHost.channel.invokeMethod<String>(
      'acquire',
      args,
    );
    final second = await WebRuntimeHost.channel.invokeMethod<String>(
      'acquire',
      args,
    );
    if (first == null || first != second) {
      throw StateError('Service was not shared');
    }
    final origin = Uri.parse(first);
    Future<String> page() async {
      final request = await client.getUrl(origin.replace(path: '/interpreter'));
      request.headers.set('accept', 'text/html');
      final response = await request.close();
      if (response.statusCode != 200) throw StateError('History route failed');
      return utf8.decoder.bind(response).join();
    }

    final html = await page();
    final token = RegExp(r'token="([^"]+)"').firstMatch(html)!.group(1)!;
    Future<void> apply(Map<String, String> operation) async {
      final request = await client.postUrl(
        origin.resolve('/__interpreter/state'),
      );
      request.headers.set('origin', origin.origin);
      request.headers.set('x-interpreter-token', token);
      request.write(jsonEncode(operation));
      final response = await request.close();
      await response.drain<void>();
      if (response.statusCode != 200) throw StateError('State mutation failed');
    }

    const secret = 'runtime-smoke-test-token';
    await apply({'op': 'set', 'key': 'token', 'value': secret});
    final encrypted = await File('${storage.path}/web-state.dpapi')
        .readAsBytes();
    if (utf8.decode(encrypted, allowMalformed: true).contains(secret)) {
      throw StateError('State was written in plaintext');
    }
    final plain = await WebRuntimeHost.channel.invokeMethod<Uint8List>(
      'unprotect',
      encrypted,
    );
    if (plain == null || jsonDecode(utf8.decode(plain))['token'] != secret) {
      throw StateError('DPAPI round trip failed');
    }
    if (!(await page()).contains(secret)) {
      throw StateError('State was not restored before module loading');
    }
    await apply({'op': 'remove', 'key': 'token'});
    if ((await page()).contains(secret)) {
      throw StateError('Logout state reappeared');
    }
    debugPrint('WEB_RUNTIME_SMOKE_TEST: passed');
  } finally {
    client.close(force: true);
    await directory.delete(recursive: true);
    if (await storage.exists()) await storage.delete(recursive: true);
  }
}
