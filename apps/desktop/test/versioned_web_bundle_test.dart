import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simultaneous_interpreter/src/versioned_web_bundle.dart';

void main() {
  late Directory root, assets, cache;
  late Map<String, dynamic> metadata;
  Future<void> bundle({String content = 'new page', String? unsafe}) async {
    final files = <String, List<int>>{
      'index.html': utf8.encode(content),
      'static/中文.js': utf8.encode('worker'),
    };
    if (unsafe != null) files[unsafe] = [1];
    final entries = files.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final manifest = <String, dynamic>{
      'schemaVersion': 1,
      'appMode': 'release',
      'entryPath': '/interpreter',
      'runtimeProfile': 'interpreter-gray',
      'webCommit': 'a' * 40,
      'files': [
        for (final entry in entries)
          {'path': entry.key, 'sha256': sha256.convert(entry.value).toString()},
      ],
    };
    manifest['resourceSha256'] = sha256
        .convert(utf8.encode(jsonEncode(manifest['files'])))
        .toString();
    final archive = Archive();
    for (final entry in entries) {
      archive.addFile(ArchiveFile.bytes(entry.key, entry.value));
    }
    archive.addFile(ArchiveFile.string('web-build.json', jsonEncode(manifest)));
    final bytes = ZipEncoder().encode(archive);
    await File('${assets.path}/web.zip').writeAsBytes(bytes);
    metadata = {
      ...manifest,
      'packageFormat': 'zip-v1',
      'archiveBytes': bytes.length,
      'archiveSha256': sha256.convert(bytes).toString(),
    };
    await File('${assets.path}/web-build.json')
        .writeAsString(jsonEncode(metadata));
  }

  Future<PreparedWebBundle> prepare({
    String version = '2.3.8+20',
    String? expected,
  }) => VersionedWebBundle.prepare(
    assets: assets,
    cacheRoot: cache,
    mode: 'release',
    version: version,
    expectedResourceSha256: metadata['resourceSha256'] as String,
    expectedArchiveSha256: expected ?? metadata['archiveSha256'] as String,
  );
  setUp(() async {
    root = await Directory.systemTemp.createTemp('si-zip-test-');
    assets = await Directory('${root.path}/assets').create();
    cache = Directory('${root.path}/not-created/cache');
    await bundle();
  });
  tearDown(() => root.delete(recursive: true));
  test(
    'creates parents, extracts nested Unicode paths and reuses valid content',
    () async {
      expect(await cache.exists(), false);
      final first = await prepare();
      expect(
        await File('${first.directory.path}/index.html').readAsString(),
        'new page',
      );
      expect(
        await File('${first.directory.path}/static/中文.js').readAsString(),
        'worker',
      );
      final stamp = File('${first.directory.path}/index.html');
      await stamp.setLastModified(DateTime(2020));
      expect((await prepare()).directory.path, first.directory.path);
      expect((await stamp.lastModified()).year, 2020);
      expect(first.directory.path, contains('2.3.8+20'));
    },
  );
  test('versions and rebuilt ZIP content use different directories', () async {
    final a = await prepare();
    final b = await prepare(version: '2.3.8+21');
    expect(a.directory.path, isNot(b.directory.path));
    await bundle(content: 'rebuilt');
    final c = await prepare();
    expect(a.directory.path, isNot(c.directory.path));
    expect(
      await File('${a.directory.path}/index.html').readAsString(),
      'new page',
    );
  });
  test('repairs stale chunks, modified entries and incomplete extraction', () async {
    final a = await prepare();
    final interrupted = await Directory(
      '${a.directory.parent.parent.path}/${(metadata['archiveSha256'] as String).substring(0, 16)}.pending-interrupted',
    ).create();
    await File('${a.directory.path}/old.js').writeAsString('stale');
    await File('${a.directory.path}/index.html').writeAsString('bad');
    await prepare();
    expect(await interrupted.exists(), false);
    expect(await File('${a.directory.path}/old.js').exists(), false);
    expect(
      await File('${a.directory.path}/index.html').readAsString(),
      'new page',
    );
    await File('${a.directory.path}/web-build.json').delete();
    await prepare();
    expect(await File('${a.directory.path}/web-build.json').exists(), true);
  });
  test(
    'rejects corrupt ZIP and EXE digest mismatch before publishing',
    () async {
      await expectLater(prepare(expected: 'f' * 64), throwsStateError);
      await File('${assets.path}/web.zip').writeAsBytes([1, 2, 3]);
      await expectLater(prepare(), throwsStateError);
      expect(await cache.exists(), false);
    },
  );
  test('rejects traversal and cleans incomplete staging', () async {
    await bundle(unsafe: '../escape.js');
    await expectLater(prepare(), throwsA(anything));
    expect(await File('${root.path}/escape.js').exists(), false);
    final directories = await cache.list(recursive: true).toList();
    expect(
      directories.whereType<Directory>().any(
        (d) => d.path.contains('.pending-'),
      ),
      false,
    );
  });
  test('serializes concurrent engines without partial content', () async {
    final paths = await Future.wait(
      List.generate(
        3,
        (_) => Isolate.run(() async {
          final result = await VersionedWebBundle.prepare(
            assets: assets,
            cacheRoot: cache,
            mode: 'release',
            version: '2.3.8+20',
          );
          return result.directory.path;
        }),
      ),
    );
    expect(paths.toSet().length, 1);
    expect(await File('${paths.first}/index.html').readAsString(), 'new page');
  });
}
