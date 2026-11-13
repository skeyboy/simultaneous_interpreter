import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../application/shortcut_coordinator.dart';

/// One process owns the file lock. Profiles share one schema-versioned document.
/// Windows commit uses ReplaceFileW; it never deletes the previous target first.
class FileShortcutStore implements ShortcutStore {
  FileShortcutStore(this.profileId, {Directory? directory})
    : directory =
          directory ??
          Directory(
            '${Platform.environment['LOCALAPPDATA']}/SimultaneousInterpreter',
          );
  final String profileId;
  final Directory directory;
  RandomAccessFile? _lock;
  Map<String, Object?> _document = {
    'schemaVersion': 1,
    'revision': 0,
    'profiles': [],
  };
  bool recoveredFromBackup = false;
  File get _file => File('${directory.path}/shortcuts.json');
  Map<String, Object?> _decode(String raw) {
    final value = jsonDecode(raw);
    if (value is! Map ||
        value['schemaVersion'] != 1 ||
        value['revision'] is! int ||
        (value['revision'] as int) < 0 ||
        value['profiles'] is! List) {
      throw const FormatException('Unsupported shortcuts file');
    }
    final ids = <String>{};
    for (final profile in value['profiles'] as List) {
      if (profile is! Map ||
          profile['profileId'] is! String ||
          !ids.add(profile['profileId'] as String) ||
          profile['bindings'] is! List ||
          profile['revision'] is! int ||
          (profile['revision'] as int) < 0) {
        throw const FormatException('Invalid shortcut profile');
      }
    }
    return Map<String, Object?>.from(value);
  }

  @override
  Future<Map<String, Object?>?> read() async {
    await directory.create(recursive: true);
    final lock = await File('${directory.path}/shortcuts.lock')
        .open(mode: FileMode.append);
    try {
      await lock.lock(FileLock.exclusive);
    } catch (_) {
      await lock.close();
      rethrow;
    }
    _lock = lock;
    if (await _file.exists()) {
      final raw = await _file.readAsString();
      // A newer schema must not be replaced by an older backup.
      Object? decoded;
      try {
        decoded = jsonDecode(raw);
      } catch (_) {
        /* Try valid backup. */
      }
      if (decoded is Map && decoded['schemaVersion'] != 1) {
        throw const FormatException('Unsupported shortcut schema version');
      }
      try {
        _document = _decode(raw);
      } catch (_) {
        _document = _decode(await File('${_file.path}.bak').readAsString());
        recoveredFromBackup = true;
      }
    } else if (await File('${_file.path}.bak').exists()) {
      _document = _decode(await File('${_file.path}.bak').readAsString());
      recoveredFromBackup = true;
    }
    for (final profile in _document['profiles'] as List) {
      if (profile['profileId'] == profileId) {
        return {
          'schemaVersion': 1,
          'revision': profile['revision'],
          'bindings': profile['bindings'],
        };
      }
    }
    return null;
  }

  @override
  Future<void> write(Map<String, Object?> value) async {
    if (_lock == null) throw StateError('Shortcut store is not owned');
    if (!recoveredFromBackup && await _file.exists()) {
      final disk = _decode(await _file.readAsString());
      if (disk['revision'] != _document['revision']) {
        throw StateError('Disk revision changed');
      }
    }
    final next = {
      'schemaVersion': 1,
      'revision': (_document['revision'] as int) + 1,
      'profiles': [
        for (final profile in _document['profiles'] as List)
          if (profile['profileId'] != profileId) profile,
        {
          'profileId': profileId,
          'revision': value['revision'],
          'bindings': value['bindings'],
        },
      ],
    };
    final temp = File('${_file.path}.tmp');
    await temp.writeAsString(jsonEncode(next), flush: true);
    await const MethodChannel('interpreter/windows').invokeMethod<void>(
      'shortcuts.commit',
      {'directory': directory.path, 'recoveredFromBackup': recoveredFromBackup},
    );
    _document = next;
    recoveredFromBackup = false;
  }

  @override
  Future<void> close() async {
    final lock = _lock;
    _lock = null;
    if (lock != null) {
      await lock.unlock();
      await lock.close();
    }
  }
}
