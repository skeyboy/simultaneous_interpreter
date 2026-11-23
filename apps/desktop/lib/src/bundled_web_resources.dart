import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Verifies the disk-served bundle before a browser or HTTP server can use it.
class BundledWebResources {
  static bool safePath(String path) =>
      !path.contains(RegExp(r'[\\:\x00-\x1f<>"|?*]')) &&
      path
          .split('/')
          .every(
            (part) =>
                part.isNotEmpty &&
                part != '.' &&
                part != '..' &&
                !RegExp(r'[. ]$').hasMatch(part) &&
                !RegExp(
                  r'^(con|prn|aux|nul|com[1-9]|lpt[1-9])(?:\.|$)',
                  caseSensitive: false,
                ).hasMatch(part),
          );
  BundledWebResources._(
    this.profile,
    this.resourceSha256,
    this.webCommit,
    this.hashRouter,
  );

  final String profile;
  final String resourceSha256;
  final String webCommit;
  final bool hashRouter;

  // Keep business persistence on the stable profile; rotate browser caches,
  // service workers and IndexedDB even for rebuilds of the same app version.
  String get browserProfile =>
      'bundle-${sha256.convert(utf8.encode('$profile|$resourceSha256'))}';

  static Future<BundledWebResources> load(
    Directory directory, {
    required String mode,
    String expectedSha256 = '',
  }) async {
    Never invalid(String reason) =>
        throw StateError('Bundled Web resource validation failed: $reason');
    final manifest = jsonDecode(
      await File('${directory.path}/web-build.json').readAsString(),
    );
    if (manifest is! Map ||
        manifest['schemaVersion'] != 1 ||
        manifest['appMode'] != mode ||
        manifest['entryPath'] !=
            (manifest['routerType'] == 'hash'
                ? '/#/interpreter'
                : '/interpreter')) {
      invalid('manifest identity');
    }
    final profile = manifest['runtimeProfile'];
    final digest = manifest['resourceSha256'];
    final commit = manifest['webCommit'];
    final entries = manifest['files'];
    final hashPattern = RegExp(r'^[0-9a-f]{64}$');
    if (profile is! String ||
        !RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(profile) ||
        digest is! String ||
        !hashPattern.hasMatch(digest) ||
        commit is! String ||
        !RegExp(r'^[0-9a-f]{40}$').hasMatch(commit) ||
        entries is! List ||
        entries.isEmpty) {
      invalid('manifest fields');
    }
    if (expectedSha256.isNotEmpty && digest != expectedSha256) {
      invalid('bundle does not belong to this executable');
    }
    final paths = <String>{};
    final normalized = <Map<String, String>>[];
    for (final entry in entries) {
      if (entry is! Map) invalid('file entry');
      final path = entry['path'];
      final hash = entry['sha256'];
      if (path is! String ||
          !safePath(path) ||
          path == 'web-build.json' ||
          !paths.add(path) ||
          hash is! String ||
          !hashPattern.hasMatch(hash)) {
        invalid('file path or hash');
      }
      normalized.add({'path': path, 'sha256': hash});
    }
    if (!paths.contains('index.html') ||
        sha256.convert(utf8.encode(jsonEncode(normalized))).toString() !=
            digest) {
      invalid('resource digest');
    }
    final actual = <String>{};
    await for (final entity in directory.list(
      recursive: true,
      followLinks: false,
    )) {
      if (entity is Link) invalid('symbolic link');
      if (entity is File) {
        final relative = entity.path
            .substring(directory.path.length + 1)
            .replaceAll('\\', '/');
        if (relative != 'web-build.json') actual.add(relative);
      }
    }
    if (actual.length != paths.length || !actual.containsAll(paths)) {
      invalid('missing or stale files');
    }
    for (final entry in normalized) {
      final hash = await sha256
          .bind(File('${directory.path}/${entry['path']}').openRead())
          .first;
      if (hash.toString() != entry['sha256']) {
        invalid('file contents: ${entry['path']}');
      }
    }
    return BundledWebResources._(
      profile,
      digest,
      commit,
      manifest['routerType'] == 'hash',
    );
  }
}
