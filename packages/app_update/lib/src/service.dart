import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'download.dart';
import 'manifest.dart';
import 'model.dart';
import 'store.dart';

/// One service per installed application instance, independent of WebViews.
class AppUpdateService {
  AppUpdateService({
    required this.platform,
    required this.trust,
    required this.store,
  });
  final UpdatePlatform platform;
  final UpdateTrust trust;
  final UpdateStore store;
  final _events = StreamController<UpdateJson>.broadcast(sync: true);
  Stream<UpdateJson> get events => _events.stream;
  UpdateJson? _task;
  UpdateManifest? _release;
  Uri? _url;
  String? _etag;
  int _highestSequence = 0;
  Future<void> _commands = Future.value();
  Future<void>? _worker;
  UpdateDownload? _download;
  bool _closed = false;
  bool _stopRequested = false;
  bool _closing = false;
  Timer? _installRetry;
  Timer? _cleanupRetry;
  int _cleanupAttempts = 0;
  final Map<String, UpdateJson> _operations = {};
  DateTime _lastProgress = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastCheckpoint = DateTime.fromMillisecondsSinceEpoch(0);

  UpdateJson get info => {
    ...platform.info,
    'bridgeProtocolVersion': 1,
    'capabilities': {
      'canDownload':
          trust.enabled &&
          platform.info['packageVerificationConfigured'] != false &&
          !_closed,
      'canResume':
          trust.enabled &&
          platform.info['packageVerificationConfigured'] != false &&
          !_closed,
      'canInstall': trust.enabled && platform.canInstall && !_closed,
      'supportsInstallCommand': true,
      'autoInstallAfterDownload': true,
      'canOpenUpdatePage': false,
      'requiresAppExit': true,
      'supportedPackageTypes': ['inno-exe'],
    },
  };
  UpdateJson? get snapshot =>
      _task == null ? null : updateObject(jsonDecode(jsonEncode(_task)));

  Future<void> start() async {
    _highestSequence =
        platform.info['releaseSequence'] as int? ??
        platform.info['buildNumber'] as int? ??
        0;
    final saved = await store.read();
    await _cleanupCompletedDirectories();
    if (saved == null) return;
    _highestSequence = max(
      _highestSequence,
      saved['highestSequence'] as int? ?? 0,
    );
    if (saved['task'] == null) return;
    _task = updateObject(saved['task']);
    final id = updateString(_task!, 'taskId', max: 80);
    if (!RegExp(r'^[a-f0-9]{32}$').hasMatch(id))
      throw const FormatException('Invalid persisted update task');
    _etag = saved['etag'] as String?;
    final operations = saved['operations'];
    if (operations is Map) {
      for (final entry in operations.entries) {
        _operations[entry.key as String] = updateObject(entry.value);
      }
    }
    try {
      _release = await UpdateManifest.verify(
        saved['signedManifest'],
        trust,
        platform.info,
        allowExpired: true,
      );
      final release = _release!;
      if (_task!['releaseId'] != release.data['releaseId'] ||
          _task!['sha256'] != release.data['sha256']) {
        throw const UpdateFault(
          'INVALID_REQUEST',
          'Persisted task identity does not match its manifest',
        );
      }
      final state = _task!['state'];
      final completedOutcome = await platform.installationResult(_directory);
      if (completedOutcome?['state'] == 'completed' &&
          ![
            'preparingInstall',
            'installerLaunched',
            'awaitingRestart',
          ].contains(state)) {
        await _state(
          state == 'installed' ? 'installed' : 'installationCompleted',
        );
        await _cleanupCurrentPackage();
        return;
      }
      if ([
        'preparingInstall',
        'installerLaunched',
        'awaitingRestart',
      ].contains(state)) {
        final outcome = await platform.installationResult(_directory);
        final installed =
            normalizeUpdateVersion(platform.info['version'] as String) ==
                release.data['version'] &&
            platform.info['buildNumber'] == release.data['buildNumber'];
        if (installed) {
          await _state('installed');
        } else if (outcome?['state'] == 'completed') {
          // A Web version label is not necessarily the installer's native build.
          // Preserve the completed result without leaving a permanently active task.
          await _state('installationCompleted');
        } else if (outcome?['state'] == 'cancelled') {
          await _verify();
          await _state(
            'readyToInstall',
            error: const UpdateFault(
              'INSTALL_CANCELLED',
              'Installation was cancelled; retry the update when ready',
              retryable: true,
            ),
          );
        } else if (outcome?['state'] == 'active') {
          await _state('installerLaunched');
        } else if (outcome?['state'] == 'awaitingRestart') {
          await _state('awaitingRestart');
        } else {
          await _state(
            'failed',
            error: UpdateFault(
              outcome?['code'] as String? ?? 'VERSION_NOT_CHANGED',
              'The previous update did not start the expected application version',
              retryable: true,
            ),
          );
        }
      } else if (['readyToInstall', 'verifying'].contains(state)) {
        await _verify();
        final previousError = _task!['error'];
        await _state('readyToInstall');
        if (previousError == null ||
            (previousError is Map && previousError['code'] == 'APP_BUSY')) {
          _scheduleInstall(Duration.zero);
        } else {
          _task!['error'] = previousError;
          await _save();
        }
      } else if (['queued', 'downloading', 'paused'].contains(state)) {
        await _syncPartialProgress();
        await _state('paused');
      }
    } on UpdateFault catch (fault) {
      await _state('failed', error: fault);
    }
    if ([
      'installed',
      'installationCompleted',
      'awaitingRestart',
    ].contains(_task?['state'])) {
      await _cleanupCurrentPackage();
    }
  }

  Future<Object?> call(Object? input, {required bool canControl}) {
    final completer = Completer<Object?>();
    _commands = _commands.then((_) async {
      try {
        if (_closed || _closing)
          throw const UpdateFault('BRIDGE_CLOSED', 'Update service is closed');
        final data = updateObject(input);
        final action = data['action'] ?? 'download';
        if (action is! String)
          throw const UpdateFault('INVALID_REQUEST', 'Invalid action');
        if (!canControl &&
            !['getState', 'subscribe', 'unsubscribe'].contains(action)) {
          throw const UpdateFault(
            'FORBIDDEN',
            'Only the main business window can control updates',
          );
        }
        if (['getState', 'subscribe', 'unsubscribe'].contains(action)) {
          if (data['taskId'] != null) _requireTask(data);
          completer.complete(snapshot ?? {'task': null});
          return;
        }
        final operation = data['operationId'];
        if (operation != null &&
            (operation is! String ||
                operation.isEmpty ||
                operation.length > 128)) {
          throw const UpdateFault('INVALID_REQUEST', 'Invalid operationId');
        }
        final fingerprint = sha256
            .convert(utf8.encode(jsonEncode(_sorted(data))))
            .toString();
        final previous = operation == null ? null : _operations[operation];
        if (previous != null) {
          if (previous['fingerprint'] != fingerprint)
            throw const UpdateFault(
              'INVALID_REQUEST',
              'operationId reused for a different request',
            );
          final previousResult = previous['result'];
          final restartDownload =
              ['download', 'resume'].contains(action) &&
              previousResult is Map &&
              previousResult['taskId'] == _task?['taskId'] &&
              ['paused', 'failed'].contains(_task?['state']);
          if (!restartDownload) {
            completer.complete(
              previousResult is Map &&
                      previousResult['taskId'] == _task?['taskId']
                  ? snapshot
                  : previousResult,
            );
            return;
          }
        }
        if (action == 'download') {
          await _create(data);
        } else {
          _requireTask(data);
          final state = _task!['state'];
          if ([
            'preparingInstall',
            'installerLaunched',
            'awaitingRestart',
            'installed',
          ].contains(state)) {
            throw const UpdateFault(
              'INVALID_STATE',
              'Update has already been handed to the installer',
            );
          }
          switch (action) {
            case 'pause':
              if (state != 'downloading' && state != 'queued')
                throw const UpdateFault(
                  'INVALID_STATE',
                  'Task is not downloading',
                );
              await _stopWorker();
              await _state('paused');
            case 'resume':
              if (!['paused', 'failed'].contains(state))
                throw const UpdateFault('INVALID_STATE', 'Task cannot resume');
              final resumeUrl = data['url'] == null
                  ? _url
                  : trust.validateUrl(updateString(data, 'url'));
              if (resumeUrl == null)
                throw const UpdateFault(
                  'DOWNLOAD_URL_EXPIRED',
                  'Supply a refreshed download URL',
                  retryable: true,
                );
              await _resumeDownload(resumeUrl);
            case 'cancel':
              await _stopWorker();
              await _state('cancelled');
              if (await _directory.exists())
                await _directory.delete(recursive: true);
            case 'defer':
              throw const UpdateFault(
                'AUTO_INSTALL_ENABLED',
                'Verified updates install automatically; defer is no longer supported',
              );
            case 'install':
              if (state != 'readyToInstall')
                throw const UpdateFault(
                  'INVALID_STATE',
                  'Task is not ready to install',
                );
              if (normalizeUpdateVersion(updateString(data, 'key', max: 128)) !=
                  _task!['key']) {
                throw const UpdateFault(
                  'INVALID_REQUEST',
                  'Install version does not match the downloaded task',
                );
              }
              if (!platform.canInstall)
                throw const UpdateFault(
                  'UNSUPPORTED_INSTALL_MODE',
                  'This application cannot install updates',
                );
              await _stopWorker();
              await _refreshRelease();
              if (await platform.isBusy()) {
                _scheduleInstall(const Duration(seconds: 2));
                throw const UpdateFault(
                  'APP_BUSY',
                  'Finish the current session before installing',
                  retryable: true,
                );
              }
              await _state('preparingInstall');
              _stopRequested = false;
              _worker = Future<void>(_install).catchError(_workerFailure);
            default:
              throw const UpdateFault(
                'INVALID_REQUEST',
                'Unknown update action',
              );
          }
        }
        final result = snapshot;
        if (operation != null) {
          _operations[operation as String] = {
            'fingerprint': fingerprint,
            'result': result,
          };
          while (_operations.length > 64) {
            _operations.remove(_operations.keys.first);
          }
          await _save();
        }
        completer.complete(result);
      } catch (error, stack) {
        completer.completeError(
          error is UpdateFault ? error : _fault(error),
          stack,
        );
      }
    });
    return completer.future;
  }

  void _requireTask(UpdateJson data) {
    if (_task == null ||
        updateString(data, 'taskId', max: 80) != _task!['taskId']) {
      throw const UpdateFault(
        'TASK_NOT_FOUND',
        'Update task is no longer available',
      );
    }
  }

  Future<void> _create(UpdateJson data) async {
    if (!trust.enabled ||
        (!trust.allowUnsignedReleases &&
            platform.info['packageVerificationConfigured'] == false)) {
      throw const UpdateFault(
        'UPDATE_NOT_CONFIGURED',
        'Release verification keys are not configured',
      );
    }
    final url = trust.validateUrl(updateString(data, 'url'));
    final version = normalizeUpdateVersion(updateString(data, 'key', max: 128));
    final identity = sha256
        .convert(utf8.encode('${url.origin}${url.path}'))
        .toString();
    if (_task?['key'] == version &&
        _task?['downloadIdentity'] == identity &&
        [
          'installed',
          'installationCompleted',
          'awaitingRestart',
        ].contains(_task?['state'])) {
      await _cleanupCurrentPackage();
      return;
    }
    if (trust.allowUnsignedReleases &&
        data['signedManifest'] == null &&
        _task != null) {
      if ([
        'preparingInstall',
        'installerLaunched',
        'awaitingRestart',
      ].contains(_task!['state'])) {
        final outcome = await platform.installationResult(_directory);
        if ((_task!['state'] == 'preparingInstall' && _worker != null) ||
            outcome?['state'] == 'active' ||
            outcome?['state'] == 'awaitingRestart')
          return;
        await _state(
          outcome?['state'] == 'completed' ? 'installationCompleted' : 'failed',
        );
        if (outcome?['state'] == 'completed') {
          await _cleanupCurrentPackage();
          if (_task?['key'] == version &&
              (_task?['downloadIdentity'] == identity ||
                  (_task?['downloadIdentity'] == null &&
                      _task?['fileName'] == url.pathSegments.last)))
            return;
        }
      }
      final sameFile =
          _task!['downloadIdentity'] == identity ||
          (_task!['downloadIdentity'] == null &&
              _task!['fileName'] == url.pathSegments.last);
      final sameTarget =
          _task!['key'] == version && sameFile && _release?.unsigned == true;
      if (sameTarget &&
          ['queued', 'downloading', 'verifying'].contains(_task!['state']))
        return;
      if (sameTarget &&
          ![
            'cancelled',
            'installed',
            'installationCompleted',
          ].contains(_task!['state'])) {
        _task!['downloadIdentity'] = identity;
        await _resumeDownload(url);
        return;
      }
      // Legacy Web callers have no cancel/replace UI. A new download request
      // supersedes an unhanded old task; stop its worker before switching files.
      await _stopWorker();
      await _state('cancelled');
    }
    final release =
        data['signedManifest'] == null && trust.allowUnsignedReleases
        ? await UpdateManifest.fromUrl(
            url,
            version,
            trust,
            platform.info,
            _highestSequence + 1,
          )
        : await UpdateManifest.verify(
            data['signedManifest'],
            trust,
            platform.info,
          );
    if (version != release.data['version'])
      throw const UpdateFault(
        'INVALID_REQUEST',
        'key must match the signed target version',
      );
    final sameRelease =
        _task != null &&
        _task!['releaseId'] == release.data['releaseId'] &&
        _task!['sha256'] == release.data['sha256'];
    if (sameRelease && ['paused', 'failed'].contains(_task!['state'])) {
      // Use freshly verified metadata (including a renewed manifest expiry).
      _release = release;
      await _resumeDownload(url);
      return;
    }
    if (sameRelease && !['cancelled', 'installed'].contains(_task!['state']))
      return;
    final sequence = release.data['releaseSequence'] as int;
    if (sequence < _highestSequence ||
        (sequence == _highestSequence && !sameRelease)) {
      throw const UpdateFault(
        'DOWNGRADE_REJECTED',
        'Release sequence must increase',
      );
    }
    if (_task != null &&
        ![
          'cancelled',
          'failed',
          'installed',
          'installationCompleted',
        ].contains(_task!['state'])) {
      throw const UpdateFault(
        'TASK_CONFLICT',
        'Cancel the existing update task before selecting another release',
      );
    }
    await _stopWorker();
    await store.directory.create(recursive: true);
    final available = await platform.availableBytes(store.directory);
    final requiredBytes =
        (release.data['sizeBytes'] as int) * 4 + 64 * 1024 * 1024;
    if (available != null && available < requiredBytes) {
      throw UpdateFault(
        'DISK_SPACE_INSUFFICIENT',
        'Insufficient space for download and installation: availableBytes=$available, requiredBytes=$requiredBytes',
        retryable: true,
      );
    }
    _release = release;
    _url = url;
    _etag = null;
    final random = Random.secure();
    _task = {
      'taskId': List.generate(
        16,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join(),
      'releaseId': release.data['releaseId'],
      'key': version,
      'downloadIdentity': identity,
      'fileName':
          url.pathSegments.isNotEmpty &&
              RegExp(r'^[a-zA-Z0-9_. -]{1,160}$')
                  .hasMatch(url.pathSegments.last)
          ? url.pathSegments.last
          : 'downloaded-package.bin',
      'sha256': release.data['sha256'],
      'revision': 0,
      'downloadedBytes': 0,
      'totalBytes': release.data['sizeBytes'],
      'progress': 0.0,
      'bytesPerSecond': null,
      'etaSeconds': null,
    };
    _highestSequence = sequence;
    await _state('queued');
    _beginDownload();
  }

  Directory get _directory =>
      Directory('${store.directory.path}/${_task!['taskId']}');

  /// Successful installation consumes the package. Keep the small result/log
  /// records so future Web checks do not mistake a leftover file for a new task.
  Future<bool> _cleanupDirectory(Directory directory) async {
    if (await FileSystemEntity.type(directory.path, followLinks: false) !=
        FileSystemEntityType.directory)
      return true;
    var complete = true;
    await for (final entry in directory.list(followLinks: false)) {
      if (await FileSystemEntity.type(entry.path, followLinks: false) !=
          FileSystemEntityType.file)
        continue;
      final name = entry.uri.pathSegments.last.toLowerCase();
      if (!(name.endsWith('.exe') || name.endsWith('.part'))) continue;
      try {
        await File(entry.path).delete();
      } on FileSystemException {
        complete = false;
      }
    }
    return complete;
  }

  Future<void> _cleanupCurrentPackage() async {
    final task = _task;
    if (task == null) return;
    final directory = _directory;
    try {
      final outcome = await platform.installationResult(directory);
      if (outcome?['state'] == 'active') return;
      final complete = await _cleanupDirectory(directory);
      if (!identical(task, _task)) return;
      task['cleanupPending'] = !complete;
      if (complete)
        task['packageCleanedAt'] = DateTime.now().toUtc().toIso8601String();
      await _save();
      if (!complete && !_closing && !_closed && _cleanupAttempts++ < 3) {
        _cleanupRetry?.cancel();
        _cleanupRetry = Timer(const Duration(seconds: 5), () {
          if (identical(task, _task)) unawaited(_cleanupCurrentPackage());
        });
      }
    } on FileSystemException {
      if (!identical(task, _task)) return;
      task['cleanupPending'] = true;
      await _save();
    }
  }

  Future<void> _cleanupCompletedDirectories() async {
    if (!await store.directory.exists()) return;
    await for (final entry in store.directory.list(followLinks: false)) {
      if (await FileSystemEntity.type(entry.path, followLinks: false) !=
              FileSystemEntityType.directory ||
          !RegExp(r'^[a-f0-9]{32}$')
              .hasMatch(entry.uri.pathSegments.where((s) => s.isNotEmpty).last))
        continue;
      try {
        final outcome = await platform.installationResult(
          Directory(entry.path),
        );
        if (['completed', 'awaitingRestart'].contains(outcome?['state'])) {
          await _cleanupDirectory(Directory(entry.path));
        }
      } on FileSystemException {
        /* Locked files are retried on next startup. */
      }
    }
  }

  String get _fileName {
    final name = _task?['fileName'] as String? ?? 'setup.exe';
    if (!RegExp(r'^[a-zA-Z0-9_][a-zA-Z0-9_. -]{0,159}$').hasMatch(name)) {
      throw const UpdateFault(
        'INVALID_REQUEST',
        'Invalid cached package filename',
      );
    }
    return name;
  }

  File get _part => File('${_directory.path}/$_fileName.part');
  File get _package => File('${_directory.path}/$_fileName');
  Future<void> _refreshRelease() async {
    _release = await UpdateManifest.verify(
      _release?.envelope,
      trust,
      platform.info,
    );
  }

  Future<void> _syncPartialProgress() async {
    final bytes = await _part.exists() ? await _part.length() : 0;
    final size = _release!.size;
    _task!['downloadedBytes'] = min(bytes, size);
    _task!['progress'] = size == 0 ? 0.0 : min(bytes, size) * 100 / size;
    _task!['bytesPerSecond'] = null;
    _task!['etaSeconds'] = null;
    _lastProgress = DateTime.fromMillisecondsSinceEpoch(0);
    _lastCheckpoint = DateTime.fromMillisecondsSinceEpoch(0);
  }

  Future<void> _resumeDownload(Uri url) async {
    await _stopWorker();
    await _refreshRelease();
    _url = url;
    if (await _package.exists()) {
      await _verify();
      await _state('readyToInstall');
      _scheduleInstall(Duration.zero);
    } else {
      await _syncPartialProgress();
      await _state('queued');
      _beginDownload();
    }
  }

  void _beginDownload() {
    _stopRequested = false;
    _worker = Future<void>(_runDownload).catchError(_workerFailure);
  }

  Future<void> _runDownload() async {
    if (_stopRequested) return;
    final download = _download = UpdateDownload(trust);
    try {
      final size = _release!.data['sizeBytes'] as int;
      var attempts = 0;
      final started = DateTime.now();
      final initial = _task!['downloadedBytes'] as int;
      await _state('downloading');
      while (true) {
        try {
          _etag = await download.run(
            url: _url!,
            file: _part,
            size: size,
            etag: _etag,
            onProgress: (bytes, etag) async {
              _etag = etag;
              _task!['downloadedBytes'] = bytes;
              _task!['progress'] = size == 0 ? 0.0 : bytes * 100 / size;
              final elapsed =
                  DateTime.now().difference(started).inMilliseconds / 1000;
              final speed = elapsed > 0
                  ? max(0, bytes - initial) / elapsed
                  : 0.0;
              _task!['bytesPerSecond'] = speed;
              _task!['etaSeconds'] = speed > 0
                  ? ((size - bytes) / speed).ceil()
                  : null;
              if (DateTime.now().difference(_lastProgress).inMilliseconds >=
                  250) {
                _lastProgress = DateTime.now();
                _publish();
              }
              if (DateTime.now().difference(_lastCheckpoint).inSeconds >= 2) {
                _lastCheckpoint = DateTime.now();
                await _save();
              }
            },
          );
          break;
        } catch (error) {
          if (download.cancelled) return;
          final retry =
              error is SocketException ||
              error is TimeoutException ||
              error is HttpException ||
              (error is UpdateFault && error.code == 'NETWORK_ERROR');
          if (!retry || attempts >= 3) rethrow;
          await _save();
          final wait = error is UpdateFault ? error.retryAfter : null;
          await download.waitForRetry(
            wait ??
                Duration(
                  milliseconds: (1000 << attempts) + Random().nextInt(250),
                ),
          );
          if (download.cancelled) return;
          attempts++;
        }
      }
      if (download.cancelled) return;
      await _state('verifying');
      await _verify();
      if (!download.cancelled && !_closing) {
        await _state('readyToInstall');
        await _install();
      }
    } catch (error) {
      if (!download.cancelled) {
        final fault = _fault(error);
        if ([
          'PACKAGE_HASH_MISMATCH',
          'INVALID_DOWNLOAD_RESPONSE',
        ].contains(fault.code)) {
          if (await _part.exists()) await _part.delete();
          if (await _package.exists()) await _package.delete();
          _etag = null;
        }
        await _state(
          fault.code == 'DOWNLOAD_URL_EXPIRED' ? 'paused' : 'failed',
          error: fault,
        );
      }
    } finally {
      if (identical(_download, download)) _download = null;
    }
  }

  Future<void> _verify() async {
    await _refreshRelease();
    final file = await _package.exists() ? _package : _part;
    if (!await file.exists() || await file.length() != _release!.size) {
      throw const UpdateFault(
        'PACKAGE_HASH_MISMATCH',
        'Downloaded file is incomplete',
      );
    }
    final hash = (await sha256.bind(file.openRead()).first).toString();
    if (_release!.unsigned && _release!.sha256 == '0' * 64) {
      _release = _release!.withHash(hash);
      _task!['sha256'] = hash;
    } else if (hash != _release!.sha256) {
      throw const UpdateFault(
        'PACKAGE_HASH_MISMATCH',
        'Downloaded package failed integrity verification',
      );
    }
    if (!_release!.unsigned) await platform.verifyInstaller(file);
    if (file.path == _part.path) await file.rename(_package.path);
    _task!['downloadedBytes'] = _release!.data['sizeBytes'];
    _task!['progress'] = 100.0;
  }

  Future<void> _install() async {
    try {
      if (_closing || _closed || _stopRequested) return;
      _installRetry?.cancel();
      if (!_package.path.toLowerCase().endsWith('.exe')) {
        throw const UpdateFault(
          'UNSUPPORTED_PACKAGE_TYPE',
          '下载完成，但该文件不是受支持的 Windows EXE 安装包。请检查更新地址。',
        );
      }
      final input = await _package.open();
      List<int> header;
      try {
        header = await input.read(2);
      } finally {
        await input.close();
      }
      if (header.length != 2 || header[0] != 0x4d || header[1] != 0x5a) {
        throw const UpdateFault(
          'UNSUPPORTED_PACKAGE_TYPE',
          '下载完成，但文件内容不是 Windows 可执行安装包。请检查更新地址。',
        );
      }
      if (!platform.canInstall) {
        throw const UpdateFault(
          'UNSUPPORTED_INSTALL_MODE',
          'This application cannot install updates',
        );
      }
      if (await platform.isBusy()) {
        throw const UpdateFault(
          'APP_BUSY',
          'Application is busy',
          retryable: true,
        );
      }
      await _state('preparingInstall');
      await _verify();
      if (await platform.isBusy())
        throw const UpdateFault(
          'APP_BUSY',
          'Application is busy',
          retryable: true,
        );
      if (_closing || _closed || _stopRequested) return;
      await platform.handoff(
        file: _package,
        task: snapshot!,
        directory: _directory,
      );
      await _state('installerLaunched');
      await platform.exitApplication();
    } catch (error) {
      final fault = _fault(error);
      await _state(
        fault.code == 'APP_BUSY' ? 'readyToInstall' : 'failed',
        error: fault,
      );
      if (fault.code == 'APP_BUSY')
        _scheduleInstall(const Duration(seconds: 2));
    }
  }

  void _scheduleInstall(Duration delay) {
    _installRetry?.cancel();
    if (_closing || _closed) return;
    _installRetry = Timer(delay, () {
      if (_closing || _closed || _task?['state'] != 'readyToInstall') return;
      _stopRequested = false;
      _worker = Future<void>(_install).catchError(_workerFailure);
    });
  }

  void _workerFailure(Object error) {
    if (_task == null || _closed) return;
    _task!['state'] = 'failed';
    _task!['error'] = _fault(error).toJson();
    // Storage failures may prevent a checkpoint, but must still reach the UI.
    _publish();
  }

  UpdateFault _fault(Object error) {
    if (error is UpdateFault) return error;
    if (error is FileSystemException)
      return const UpdateFault(
        'FILE_WRITE_FAILED',
        'Cannot access update storage',
        retryable: true,
      );
    return const UpdateFault(
      'NETWORK_ERROR',
      'Update operation failed',
      retryable: true,
    );
  }

  Future<void> _state(String state, {UpdateFault? error}) async {
    _task!['state'] = state;
    _task!['error'] = error?.toJson();
    _touch();
    await _save();
    if (!_closed) _events.add(snapshot!);
  }

  void _touch() {
    _task!['revision'] = (_task!['revision'] as int) + 1;
    _task!['updatedAt'] = DateTime.now().toUtc().toIso8601String();
  }

  void _publish() {
    _touch();
    if (!_closed) _events.add(snapshot!);
  }

  Future<void> _save() => store.write({
    'schemaVersion': 1, 'task': _task, 'signedManifest': _release?.envelope,
    'highestSequence': _highestSequence,
    'etag': _etag,
    'operations': _operations,
    // Signed URL credentials are intentionally not persisted.
  });
  Future<void> _stopWorker() async {
    _cleanupRetry?.cancel();
    _installRetry?.cancel();
    _stopRequested = true;
    _download?.abort();
    await _worker;
    _worker = null;
  }

  Future<void> close() async {
    _cleanupRetry?.cancel();
    _closing = true;
    _installRetry?.cancel();
    await _commands;
    if (!['installerLaunched', 'preparingInstall'].contains(_task?['state']))
      await _stopWorker();
    if (_task != null) await _save();
    _closed = true;
    await _events.close();
  }
}

Object? _sorted(Object? value) {
  if (value is Map)
    return {
      for (final key in value.keys.cast<String>().toList()..sort())
        key: _sorted(value[key]),
    };
  if (value is List) return value.map(_sorted).toList();
  return value;
}
