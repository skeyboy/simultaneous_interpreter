import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:simultaneous_interpreter/src/bundled_web_resources.dart';

void main() {
  late Directory directory;
  late Map<String, Object> manifest;
  Future<void> writeBundle(String script) async {
    await File('${directory.path}/index.html')
        .writeAsString('<html>app</html>');
    await Directory('${directory.path}/static').create();
    await File('${directory.path}/static/app.js').writeAsString(script);
    final entries = [
      {
        'path': 'index.html',
        'sha256': sha256.convert(utf8.encode('<html>app</html>')).toString(),
      },
      {
        'path': 'static/app.js',
        'sha256': sha256.convert(utf8.encode(script)).toString(),
      },
    ];
    manifest = {
      'schemaVersion': 1,
      'appMode': 'release',
      'entryPath': '/interpreter',
      'runtimeProfile': 'interpreter-production',
      'webCommit': 'a' * 40,
      'files': entries,
      'resourceSha256': sha256
          .convert(utf8.encode(jsonEncode(entries)))
          .toString(),
    };
    await File('${directory.path}/web-build.json')
        .writeAsString(jsonEncode(manifest));
  }

  Future<BundledWebResources> load({String expected = ''}) =>
      BundledWebResources.load(
        directory,
        mode: 'release',
        expectedSha256: expected,
      );
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('si-resource-test-');
    await writeBundle('old');
  });
  tearDown(() => directory.delete(recursive: true));
  test(
    'hash router identity accepts fragment entry and preserves router mode',
    () async {
      manifest['routerType'] = 'hash';
      manifest['entryPath'] = '/#/interpreter';
      await File('${directory.path}/web-build.json')
          .writeAsString(jsonEncode(manifest));
      expect((await load()).hashRouter, true);
      manifest['entryPath'] = '/interpreter';
      await File('${directory.path}/web-build.json')
          .writeAsString(jsonEncode(manifest));
      await expectLater(load(), throwsStateError);
    },
  );

  test('same content reuses browser identity; changed content rotates only browser profile', () async {
    final first = await load(expected: manifest['resourceSha256'] as String);
    expect((await load()).browserProfile, first.browserProfile);
    await writeBundle('new');
    final second = await load();
    expect(second.profile, first.profile);
    expect(second.browserProfile, isNot(first.browserProfile));
    expect(second.browserProfile.length, lessThanOrEqualTo(80));
    await expectLater(load(expected: first.resourceSha256), throwsStateError);
  });
  test('rejects changed files, removed files and extra stale chunks', () async {
    await File('${directory.path}/static/app.js').writeAsString('tampered');
    await expectLater(load(), throwsStateError);
    await writeBundle('old');
    await File('${directory.path}/static/app.js').delete();
    await expectLater(load(), throwsStateError);
    await writeBundle('old');
    await File('${directory.path}/static/old.js').writeAsString('obsolete');
    await expectLater(load(), throwsStateError);
  });
  test(
    'rejects wrong mode, malformed digest and traversal before reading files',
    () async {
      await expectLater(
        BundledWebResources.load(directory, mode: 'debug'),
        throwsStateError,
      );
      manifest['resourceSha256'] = 'f' * 64;
      await File('${directory.path}/web-build.json')
          .writeAsString(jsonEncode(manifest));
      await expectLater(load(), throwsStateError);
      (manifest['files'] as List)[0] = {
        'path': '../outside',
        'sha256': 'a' * 64,
      };
      await File('${directory.path}/web-build.json')
          .writeAsString(jsonEncode(manifest));
      await expectLater(load(), throwsStateError);
    },
  );
}
