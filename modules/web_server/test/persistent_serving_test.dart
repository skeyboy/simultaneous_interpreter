import 'dart:convert';
import 'dart:io';
import 'package:interpreter_web_server/interpreter_web_server.dart';
import 'package:test/test.dart';

void main() {
  test(
    'injected adapter restores before startup and persists storage operations',
    () async {
      final source = WebStateStore({'token': 'restored'}, (_) async {})
          .bootstrapScript('host-token')
          .replaceFirst('<script>', '')
          .replaceFirst('</script>', '');
      final result = await Process.run('node', [
        '-e',
        '''
      const vm=require('node:vm'),assert=require('node:assert/strict');
      class Storage{constructor(){this.data=new Map()}getItem(k){return this.data.get(k)??null}setItem(k,v){this.data.set(k,v)}removeItem(k){this.data.delete(k)}clear(){this.data.clear()}}
      const local=new Storage(),session=new Storage(),operations=[];let fail=false;
      class XMLHttpRequest{open(method,url,async){assert.equal(method,'POST');assert.equal(url,'/__interpreter/state');assert.equal(async,false)}setRequestHeader(){}send(body){operations.push(JSON.parse(body));this.status=fail?500:200}}
      vm.runInNewContext(${jsonEncode(source)},{window:{localStorage:local},Storage,XMLHttpRequest});
      assert.equal(local.getItem('token'),'restored');
      local.setItem('node','cn');assert.deepEqual(operations.pop(),{op:'set',key:'node',value:'cn'});
      local.removeItem('token');assert.deepEqual(operations.pop(),{op:'remove',key:'token'});
      session.setItem('temporary','x');assert.equal(operations.length,0);
      fail=true;assert.throws(()=>local.setItem('node','us'),/persistence/);assert.equal(local.getItem('node'),'cn');operations.pop();
      fail=false;local.clear();assert.deepEqual(operations.pop(),{op:'clear'});assert.equal(local.getItem('node'),null);
    ''',
      ]);
      expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
    },
  );
  late Directory directory;
  late LocalWebServer server;
  late HttpClient client;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('persistent-web-');
    await File('${directory.path}/index.html').writeAsString(
      '<html><head><script type="module" src="/app.js"></script></head><body>interpreter</body></html>',
    );
    await File('${directory.path}/app.js').writeAsString('console.log("app")');
    server = LocalWebServer();
    client = HttpClient()..findProxy = (_) => 'DIRECT';
  });
  tearDown(() async {
    client.close(force: true);
    await server.stop();
    await directory.delete(recursive: true);
  });
  test(
    'retains a successful port and reuses its persisted value after restart',
    () async {
      final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = probe.port;
      await probe.close();
      final store = PortStore(Directory('${directory.path}/state'));
      expect(await store.read(fallback: port), port);
      final first = await server.start(
        directory: directory.path,
        port: port,
        retryOnConflict: true,
        localhost: true,
      );
      await store.write(first.port);
      final occupied = ServerSocket.bind(
        InternetAddress.loopbackIPv4,
        first.port,
      );
      await expectLater(occupied, throwsA(isA<SocketException>()));
      await server.stop();
      final next = await server.start(
        directory: directory.path,
        port: await store.read(fallback: 8081),
        retryOnConflict: true,
        localhost: true,
      );
      expect(next, first);
    },
  );
  test(
    'an occupied candidate increments without connecting to the other server',
    () async {
      final occupied = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      occupied.listen((request) {
        request.response.write('wrong app');
        request.response.close();
      });
      try {
        final uri = await server.start(
          directory: directory.path,
          port: occupied.port,
          retryOnConflict: true,
          localhost: true,
          historyFallback: true,
        );
        expect(uri.port, greaterThan(occupied.port));
        final request = await client.getUrl(uri.resolve('/interpreter'));
        request.headers.set('accept', 'text/html');
        final response = await request.close();
        expect(response.statusCode, 200);
        expect(
          await utf8.decoder.bind(response).join(),
          contains('interpreter'),
        );
      } finally {
        await occupied.close(force: true);
      }
    },
  );
  test(
    'history navigation falls back but missing resources, APIs and traversal do not',
    () async {
      final uri = await server.start(
        directory: directory.path,
        historyFallback: true,
      );
      for (final route in [
        '/interpreter',
        '/interpreter/name?room=1',
        '/login',
      ]) {
        final request = await client.getUrl(uri.resolve(route));
        request.headers.set('accept', 'text/html');
        final response = await request.close();
        expect(response.statusCode, 200, reason: route);
        await response.drain<void>();
      }
      for (final route in [
        '/static/missing.js',
        '/assets/missing',
        '/api/meeting',
        '/%2e%2e/private',
        '/missing.wasm',
      ]) {
        final request = await client.getUrl(Uri.parse('$uri$route'));
        request.headers.set('accept', 'text/html');
        final response = await request.close();
        expect(response.statusCode, isNot(200), reason: route);
        await response.drain<void>();
      }
      final head = await client.openUrl('HEAD', uri.resolve('/interpreter'));
      head.headers.set('accept', 'text/html');
      final response = await head.close();
      expect(response.statusCode, 200);
      expect(await response.toList(), isEmpty);
    },
  );
  test(
    'port records recover from corrupt JSON and replace existing records',
    () async {
      final store = PortStore(directory);
      await File('${directory.path}/web-server.json').writeAsString('broken');
      expect(await store.read(fallback: 8081), 8081);
      expect(
        await directory
            .list()
            .where((entry) => entry.path.endsWith('.corrupt'))
            .length,
        1,
      );
      await store.write(8082);
      await store.write(8083);
      expect(await store.read(fallback: 8081), 8083);
    },
  );
  test(
    'storage is injected before Web modules, persisted by delta and protected against foreign requests',
    () async {
      var saved = '';
      final state = WebStateStore({'token': 'old</script>'}, (json) async {
        saved = json;
      });
      final uri = await server.start(
        directory: directory.path,
        historyFallback: true,
        state: state,
      );
      final anonymous = await client.getUrl(
        uri.replace(path: '/interpreter', query: ''),
      );
      anonymous.headers.set('accept', 'text/html');
      final denied = await anonymous.close();
      expect(denied.statusCode, 403);
      await denied.drain<void>();
      final request = await client.getUrl(uri.replace(path: '/interpreter'));
      request.headers.set('accept', 'text/html');
      final authorizedPage = await request.close();
      final cookie = authorizedPage.cookies.single;
      expect(cookie.httpOnly, true);
      final html = await utf8.decoder.bind(authorizedPage).join();
      final refresh = await client.getUrl(
        uri.replace(path: '/interpreter', query: ''),
      );
      refresh.headers.set('accept', 'text/html');
      refresh.cookies.add(cookie);
      final refreshed = await refresh.close();
      expect(refreshed.statusCode, 200);
      await refreshed.drain<void>();
      expect(
        html.indexOf('const snapshot'),
        lessThan(html.indexOf('type="module"')),
      );
      expect(html, contains(r'old\u003c/script>'));
      final token = RegExp(r'token="([^"]+)"').firstMatch(html)!.group(1)!;
      Future<int> post(
        Map<String, Object?> data, {
        bool authorized = true,
      }) async {
        final request = await client.postUrl(
          uri.resolve('/__interpreter/state'),
        );
        request.headers.set(
          'origin',
          authorized ? uri.origin : 'https://other.example',
        );
        request.headers.set('x-interpreter-token', token);
        request.write(jsonEncode(data));
        final response = await request.close();
        await response.drain<void>();
        return response.statusCode;
      }

      expect(
        await post({
          'op': 'set',
          'key': 'node',
          'value': 'cn',
        }, authorized: false),
        403,
      );
      expect(saved, isEmpty);
      expect(await post({'op': 'set', 'key': 'node', 'value': 'cn'}), 200);
      expect(jsonDecode(saved), {'token': 'old</script>', 'node': 'cn'});
      expect(await post({'op': 'remove', 'key': 'token'}), 200);
      expect(jsonDecode(saved), {'node': 'cn'});
      expect(await post({'op': 'clear'}), 200);
      expect(jsonDecode(saved), isEmpty);
    },
  );
  test('a failed storage write does not poison later operations', () async {
    var fail = true;
    var saved = '';
    final state = WebStateStore({}, (json) async {
      if (fail) throw const FileSystemException('failed');
      saved = json;
    });
    await expectLater(
      state.apply({'op': 'set', 'key': 'token', 'value': 'invalid'}),
      throwsA(isA<FileSystemException>()),
    );
    fail = false;
    await state.apply({'op': 'set', 'key': 'node', 'value': 'cn'});
    expect(jsonDecode(saved), {'node': 'cn'});
  });
}
