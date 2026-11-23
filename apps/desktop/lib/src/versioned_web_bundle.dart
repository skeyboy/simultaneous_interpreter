import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';

import 'bundled_web_resources.dart';

class PreparedWebBundle {
  PreparedWebBundle(this.directory, this.resources, this.version);
  final Directory directory;
  final BundledWebResources resources;
  final String version;
}

/// Publishes only completely extracted and verified resources to HTTP servers.
class VersionedWebBundle {
  static final _pending = <String, Future<PreparedWebBundle>>{};

  static Future<PreparedWebBundle> prepare({
    required Directory assets,
    required Directory cacheRoot,
    required String mode,
    required String version,
    String expectedResourceSha256 = '',
    String expectedArchiveSha256 = '',
  }) async {
    if (!['debug', 'release'].contains(mode) ||
        !RegExp(r'^\d+\.\d+\.\d+\+\d+$').hasMatch(version)) {
      throw StateError('Invalid installed application identity');
    }
    final key =
        '${cacheRoot.absolute.path}|${assets.absolute.path}|$mode|$version|$expectedArchiveSha256|$expectedResourceSha256';
    final existing = _pending[key];
    if (existing != null) return existing;
    final operation = _prepare(
      assets,
      cacheRoot,
      mode,
      version,
      expectedResourceSha256,
      expectedArchiveSha256,
    );
    _pending[key] = operation;
    try {
      return await operation;
    } finally {
      if (identical(_pending[key], operation)) _pending.remove(key);
    }
  }

  static Future<PreparedWebBundle> _prepare(
    Directory assets,
    Directory cacheRoot,
    String mode,
    String version,
    String expectedResource,
    String expectedArchive,
  ) async {
    final metadata = jsonDecode(
      await File('${assets.path}/web-build.json').readAsString(),
    );
    if (metadata is! Map ||
        metadata['packageFormat'] != 'zip-v1' ||
        metadata['appMode'] != mode ||
        metadata['runtimeProfile'] is! String ||
        metadata['archiveSha256'] is! String ||
        !RegExp(r'^[0-9a-f]{64}$')
            .hasMatch(metadata['archiveSha256'] as String) ||
        metadata['archiveBytes'] is! int) {
      throw StateError('Invalid bundled Web ZIP metadata');
    }
    final archiveHash = metadata['archiveSha256'] as String;
    if (expectedArchive.isNotEmpty && archiveHash != expectedArchive) {
      throw StateError('Web ZIP does not belong to this executable');
    }
    final zipFile = File('${assets.path}/web.zip');
    if (await zipFile.length() != metadata['archiveBytes'] ||
        (await sha256.bind(zipFile.openRead()).first).toString() !=
            archiveHash) {
      throw StateError('Bundled Web ZIP hash mismatch');
    }
    final profileHash = sha256
        .convert(utf8.encode(metadata['runtimeProfile'] as String))
        .toString()
        .substring(0, 12);
    final versions = Directory('${cacheRoot.path}/$mode/$profileHash/$version');
    await versions.create(recursive: true);
    final id = archiveHash.substring(0, 16);
    final target = Directory('${versions.path}/$id');
    final content = Directory('${target.path}/content');
    final lock = await File('${versions.path}/$id.lock')
        .open(mode: FileMode.append);
    var locked = false;
    Directory? staging;
    Future<BundledWebResources> validate(Directory directory) async {
      final resources = await BundledWebResources.load(
        directory,
        mode: mode,
        expectedSha256: expectedResource.isEmpty
            ? metadata['resourceSha256'] as String
            : expectedResource,
      );
      if (resources.profile != metadata['runtimeProfile'] ||
          resources.resourceSha256 != metadata['resourceSha256'] ||
          resources.webCommit != metadata['webCommit']) {
        throw StateError('Extracted Web identity mismatch');
      }
      return resources;
    }

    try {
      await lock.lock(FileLock.blockingExclusive);
      locked = true;
      // Delete only unfinished directories for this exact resource identity.
      await for (final entity in versions.list(followLinks: false)) {
        if (entity is Directory &&
            entity.uri.pathSegments
                .where((p) => p.isNotEmpty)
                .last
                .startsWith('$id.pending-')) {
          await entity.delete(recursive: true);
        }
      }
      if (await FileSystemEntity.type(target.path, followLinks: false) ==
              FileSystemEntityType.directory &&
          await FileSystemEntity.type(content.path, followLinks: false) ==
              FileSystemEntityType.directory) {
        try {
          final resources = await validate(content);
          return PreparedWebBundle(content, resources, version);
        } on StateError {
          // Repair from the embedded ZIP below; never select another version.
        } on FileSystemException {
          // Interrupted or damaged extraction is rebuilt from trusted assets.
        } on FormatException {
          // A damaged manifest is not a reusable extraction.
        }
      }
      staging = await versions.createTemp('$id.pending-');
      final stagedContent = Directory('${staging.path}/content');
      await stagedContent.create();
      await _extractInWorker(zipFile.path, stagedContent.path);
      final resources = await validate(stagedContent);
      final type = await FileSystemEntity.type(target.path, followLinks: false);
      if (type == FileSystemEntityType.link) {
        await Link(target.path).delete();
      } else if (type == FileSystemEntityType.directory) {
        await target.delete(recursive: true);
      } else if (type != FileSystemEntityType.notFound) {
        await File(target.path).delete();
      }
      await staging.rename(target.path);
      staging = null;
      return PreparedWebBundle(content, resources, version);
    } finally {
      try {
        if (staging != null && await staging.exists()) {
          await staging.delete(recursive: true);
        }
      } finally {
        if (locked) await lock.unlock();
        await lock.close();
      }
    }
  }

  static Future<void> _extractInWorker(String zipPath, String outputPath) =>
      Isolate.run(() => _extract(File(zipPath), Directory(outputPath)));

  static void _extract(File zipFile, Directory output) {
    final input = InputFileStream(zipFile.path);
    try {
      final decoder = ZipDecoder();
      final archive = decoder.decodeStream(input, verify: true);
      final names = <String>{};
      var expanded = 0;
      if (archive.length > 20000 ||
          decoder.directory.fileHeaders.length != archive.length) {
        throw StateError('Invalid Web ZIP entry count');
      }
      for (final entry in archive) {
        if (!BundledWebResources.safePath(entry.name) ||
            !names.add(entry.name.toLowerCase()) ||
            entry.isSymbolicLink ||
            entry.isHardLink ||
            !entry.isFile ||
            (expanded += entry.size) > 1024 * 1024 * 1024) {
          throw StateError('Unsafe Web ZIP entry: ${entry.name}');
        }
      }
      for (final entry in archive) {
        final path = '${output.path}/${entry.name}';
        File(path).parent.createSync(recursive: true);
        final stream = OutputFileStream(path);
        try {
          entry.writeContent(stream);
        } finally {
          stream.closeSync();
        }
      }
    } finally {
      input.closeSync();
    }
  }
}
