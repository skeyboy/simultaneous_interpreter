// Build a Debug app with SKIP_DEV_PAGE=true, USE_BUNDLED_DEMO=true and
// DEBUG_STARTUP_URL=http://127.0.0.1:18764/interpreter?mode=refresh-test first.
// Usage: dart tool/test_windows_caption_refresh.dart <absolute-path-to-exe>
import 'dart:async';
import 'dart:convert';
import 'dart:io';

class VmClient {
  VmClient(this.socket) {
    socket.listen((message) {
      final data = jsonDecode(message as String) as Map<String, dynamic>;
      final pending = requests.remove(data['id']);
      if (pending == null) return;
      if (data['error'] != null) {
        pending.completeError(StateError('${data['error']}'));
      } else {
        pending.complete(data['result'] as Map<String, dynamic>);
      }
    });
  }
  final WebSocket socket;
  final requests = <String, Completer<Map<String, dynamic>>>{};
  int sequence = 0;
  Future<Map<String, dynamic>> call(
    String method, [
    Map<String, Object?> params = const {},
  ]) {
    final id = '${++sequence}';
    final pending = Completer<Map<String, dynamic>>();
    requests[id] = pending;
    socket.add(
      jsonEncode({
        'jsonrpc': '2.0',
        'id': id,
        'method': method,
        'params': params,
      }),
    );
    return pending.future.timeout(const Duration(seconds: 15));
  }
}

Future<void> until(bool Function() condition, String description) async {
  final timer = Stopwatch()..start();
  while (!condition()) {
    if (timer.elapsed > const Duration(seconds: 20))
      throw StateError('Timed out: $description');
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
}

Future<void> main(List<String> arguments) async {
  if (arguments.length != 1)
    throw ArgumentError('Pass the absolute Debug executable path.');
  final executable = File(arguments.single).absolute;
  final pages = <String>[];
  final locations = <String>[];
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 18764);
  server.listen((request) async {
    request.response.headers.set('Cache-Control', 'no-store');
    if (request.uri.path == '/location') {
      locations.add(request.uri.queryParameters['href'] ?? '');
      request.response.statusCode = 204;
    } else if (request.uri.path == '/favicon.ico') {
      request.response.statusCode = 204;
    } else {
      pages.add('${request.uri}');
      request.response.headers.contentType = ContentType.html;
      request.response.write('''<!doctype html><meta charset="utf-8">
<style>body{background:#141a24;color:#e4e8f0;font:20px "Segoe UI";padding:60px}b{color:#67d1b0}</style>
<h1>Title-bar refresh verification</h1><p>Document loads: <b>${pages.length}</b></p>
<script>history.replaceState(null,'','/current?keep=1#route');
fetch('/location?href='+encodeURIComponent(location.href));</script>''');
    }
    await request.response.close();
  });
  Process? app;
  VmClient? vm;
  final output = StringBuffer();
  try {
    final ready = Completer<Uri>();
    app = await Process.start(
      executable.path,
      const [],
      workingDirectory: executable.parent.path,
    );
    app.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen((
      line,
    ) {
      output.writeln(line);
      final match = RegExp(
        r'The Dart VM service is listening on (http://\S+)',
      ).firstMatch(line);
      if (match != null && !ready.isCompleted)
        ready.complete(Uri.parse(match.group(1)!));
    });
    app.stderr.transform(utf8.decoder).listen(output.write);
    final service = await ready.future.timeout(const Duration(seconds: 30));
    vm = VmClient(
      await WebSocket.connect(
        service.replace(scheme: 'ws', path: '${service.path}ws').toString(),
      ),
    );
    await until(
      () => pages.length == 1 && locations.length == 1,
      'initial WebView document',
    );
    final state = await vm.call('getVM');
    final isolateId =
        (state['isolates'] as List).singleWhere(
              (item) => item['name'] == 'main',
            )['id']
            as String;
    for (var attempt = 1; attempt <= 3; attempt++) {
      final result = await vm.call('ext.interpreter.captionRefresh', {
        'isolateId': isolateId,
      });
      if (result['type'] == 'Error') throw StateError('$result');
      await until(
        () => pages.length == attempt + 1 && locations.length == attempt + 1,
        'refresh $attempt',
      );
      if (pages.last != '/current?keep=1' ||
          !locations.last.endsWith('/current?keep=1#route')) {
        throw StateError('Current URL lost: ${pages.last}; ${locations.last}');
      }
    }
    stdout.writeln(
      'CAPTION_REFRESH_PASSED: ${jsonEncode({'refreshes': 3, 'pages': pages, 'locations': locations})}',
    );
  } catch (_) {
    stderr.writeln(jsonEncode({'pages': pages, 'locations': locations}));
    stderr.write(output);
    rethrow;
  } finally {
    await vm?.socket.close();
    app?.kill();
    await server.close(force: true);
  }
}
