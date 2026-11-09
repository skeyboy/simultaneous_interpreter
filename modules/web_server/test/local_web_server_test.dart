import 'dart:io';
import 'dart:convert';
import 'package:interpreter_web_server/interpreter_web_server.dart';
import 'package:test/test.dart';

void main() {
  late Directory temp;
  late LocalWebServer server;
  late HttpClient client;
  setUp(() async {
    temp = await Directory.systemTemp.createTemp('interpreter_static_');
    await Directory('${temp.path}/web').create();
    await File('${temp.path}/web/index.html').writeAsString('<h1>中文静态页面</h1>');
    await File(
      '${temp.path}/web/style.css',
    ).writeAsString('body {color: blue;}');
    await File('${temp.path}/private.txt').writeAsString('outside-secret');
    server = LocalWebServer();
    client = HttpClient();
  });
  tearDown(() async {
    client.close(force: true);
    await server.stop();
    await temp.delete(recursive: true);
  });
  test(
    'serves a specified folder on loopback, with MIME and missing-file behavior',
    () async {
      final origin = await server.start(directory: '${temp.path}/web');
      expect(origin.host, '127.0.0.1');
      expect(origin.port, greaterThan(0));
      final response = await (await client.getUrl(origin.resolve('/'))).close();
      expect(response.statusCode, 200);
      expect(response.headers.contentType!.mimeType, 'text/html');
      expect(await utf8.decoder.bind(response).join(), contains('中文静态页面'));
      final css = await (await client.getUrl(
        origin.resolve('/style.css'),
      )).close();
      expect(css.headers.contentType!.mimeType, 'text/css');
      await css.drain<void>();
      final missing = await (await client.getUrl(
        origin.resolve('/missing'),
      )).close();
      expect(missing.statusCode, 404);
      await missing.drain<void>();
      final traversal = await (await client.getUrl(
        Uri.parse('$origin/%2e%2e/private.txt'),
      )).close();
      expect(traversal.statusCode, isNot(200));
      expect(
        await utf8.decoder.bind(traversal).join(),
        isNot(contains('outside-secret')),
      );
    },
  );
  test('rejects invalid folders and duplicate starts', () async {
    await expectLater(
      server.start(directory: '${temp.path}/missing'),
      throwsArgumentError,
    );
    await expectLater(server.start(directory: temp.path), throwsArgumentError);
    expect(server.origin, null);
    await server.start(directory: '${temp.path}/web');
    await expectLater(
      server.start(directory: '${temp.path}/web'),
      throwsStateError,
    );
  });
  test(
    'independent servers have different ports and stop releases the port',
    () async {
      final other = LocalWebServer();
      final origin = await server.start(directory: '${temp.path}/web');
      try {
        final second = await other.start(directory: '${temp.path}/web');
        expect(second.port, isNot(origin.port));
        await server.stop();
        await server.stop();
        expect(server.origin, null);
        final rebound = await HttpServer.bind(
          InternetAddress.loopbackIPv4,
          origin.port,
        );
        await rebound.close(force: true);
      } finally {
        await other.stop();
      }
    },
  );
  test(
    'concurrent stops share completion and allow restart after binding',
    () async {
      final starting = server.start(directory: '${temp.path}/web');
      final first = server.stop();
      final second = server.stop();
      expect(identical(first, second), true);
      final origin = await starting;
      await Future.wait([first, second]);
      expect(server.origin, null);
      expect(server.directory, null);
      final restarted = await server.start(
        directory: '${temp.path}/web',
        port: origin.port,
      );
      expect(restarted.port, origin.port);
    },
  );

  test('stop during failed startup leaves the service reusable', () async {
    final starting = server.start(directory: '${temp.path}/missing');
    final failure = expectLater(starting, throwsArgumentError);
    await Future.wait([server.stop(), server.stop(), failure]);
    expect(server.origin, null);
    await server.start(directory: '${temp.path}/web');
  });
}
