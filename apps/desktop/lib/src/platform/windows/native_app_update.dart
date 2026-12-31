import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:interpreter_app_update/interpreter_app_update.dart';
import 'package:interpreter_logging/interpreter_logging.dart';
import 'package:interpreter_webview/interpreter_webview.dart';

/// Each engine has a transport; only the root engine owns files and downloads.
class NativeAppUpdate {
  static final instance = NativeAppUpdate();
  static const channel = MethodChannel('interpreter/app_update');
  AppUpdateService? service;
  WebBridgeSession? _session;
  bool _subscribed = false;
  bool _main = false;
  String? _lastLoggedState;
  void setSession(WebBridgeSession? session) {
    if (identical(_session, session)) return;
    _session = session;
    _subscribed = false;
  }

  Future<UpdateJson> getVersion() async {
    // Version information is harmless and also needed by the existing demo.
    final result = updateObject(await channel.invokeMethod<Object?>('version'));
    final session = _session;
    if (session != null) await session.sendToJs(key: 'version', data: result);
    return result;
  }

  Future<Object?> update(Object? input) async {
    try {
      final data = updateObject(input);
      final url = data['url'] is String
          ? Uri.tryParse(data['url'] as String)
          : null;
      AppLogger.instance.info(
        'appUpdate request',
        source: 'update.bridge',
        data: {
          'origin': DesktopWebRuntime.contentUri?.origin,
          'action': data['action'] ?? 'download',
          'targetVersion': data['key'],
          if (url != null) 'downloadHost': url.host,
          if (url != null) 'packagePath': url.path,
        },
      );
      if (data['action'] == null ||
          data['action'] == 'download' ||
          data['action'] == 'resume') {
        _subscribed = true;
      }
      if (data['action'] == 'subscribe') _subscribed = true;
      if (data['action'] == 'unsubscribe') _subscribed = false;
      final result = await channel.invokeMethod<Object?>('call', data);
      // A replay can reuse an active task without producing a new service event.
      // The refreshed document still needs its current progress immediately.
      if (_subscribed && result is Map && result['taskId'] != null) {
        await _send(updateObject(result));
      }
      AppLogger.instance.info(
        'appUpdate accepted',
        source: 'update.bridge',
        data: result is Map
            ? {'taskId': result['taskId'], 'state': result['state']}
            : null,
      );
      return result;
    } on PlatformException catch (error) {
      AppLogger.instance.warning(
        'appUpdate rejected',
        source: 'update.bridge',
        data: {'code': error.code},
      );
      throw UpdateFault(error.code, error.message ?? 'Update request failed');
    } on UpdateFault catch (error) {
      AppLogger.instance.warning(
        'appUpdate rejected',
        source: 'update.bridge',
        data: {'code': error.code},
      );
      rethrow;
    }
  }

  Future<void> _send(UpdateJson task) async {
    final session = _session;
    if (session == null) return;
    try {
      await session.sendToJs(key: 'appUpdateStatus', data: task);
      if ([
        'queued',
        'downloading',
        'verifying',
        'readyToInstall',
      ].contains(task['state'])) {
        await session.sendToJs(
          key: 'apkDownloadProgress',
          data: {
            'key': task['key'],
            'progress': task['progress'],
            'taskId': task['taskId'],
            'revision': task['revision'],
            'state': task['state'],
          },
        );
      }
    } catch (_) {
      // Navigation invalidates the old sender. The next document resubscribes.
      if (identical(session, _session)) {
        _session = null;
        _subscribed = false;
      }
    }
  }

  Future<void> close() async {
    setSession(null);
    if (_main) await service?.close();
  }

  Future<void> initialize(bool main) async {
    _main = main;
    channel.setMethodCallHandler((call) async {
      if (call.method == 'status') {
        if (_subscribed) await _send(updateObject(call.arguments));
        return null;
      }
      if (call.method != 'dispatch' || service == null) {
        throw MissingPluginException();
      }
      final request = updateObject(call.arguments);
      try {
        if (request['kind'] == 'version') return service!.info;
        return await service!.call(
          request['data'],
          canControl: request['isMain'] == true,
        );
      } on UpdateFault catch (fault) {
        throw PlatformException(code: fault.code, message: fault.message);
      }
    });
    if (!main) return;
    final raw = await channel.invokeMapMethod<String, Object?>('info');
    final platform = WindowsUpdatePlatform(updateObject(raw));
    final keys = updateObject(
      jsonDecode(
        const String.fromEnvironment(
          'APP_UPDATE_PUBLIC_KEYS',
          defaultValue: '{}',
        ),
      ),
    );
    final trust = UpdateTrust(
      allowUnsignedReleases: !WindowsUpdatePlatform.requireSignature,
      publicKeys: keys.map(
        (key, value) => MapEntry(key, base64Decode(value as String)),
      ),
      downloadHosts: const String.fromEnvironment(
        'APP_UPDATE_HOSTS',
        defaultValue: 'cdn.pnutsai.com',
      ).split(',').where((host) => host.isNotEmpty).toSet(),
    );
    final root = Directory(
      '${Platform.environment['LOCALAPPDATA']}/SimultaneousInterpreter/updates/'
      '${platform.info['appMode']}/${platform.info['updateEnvironment']}/'
      '${platform.storageKey(Platform.resolvedExecutable)}',
    );
    service = AppUpdateService(
      platform: platform,
      trust: trust,
      store: UpdateStore(root),
    );
    await service!.start();
    AppLogger.instance.info(
      'Update service ready',
      source: 'update',
      data: {
        'updateEnvironment': platform.info['updateEnvironment'],
        'updateChannel': platform.info['updateChannel'],
        'capabilities': service!.info['capabilities'],
        'signatureRequired': WindowsUpdatePlatform.requireSignature,
      },
    );
    service!.events.listen((task) {
      final stateKey = '${task['taskId']}:${task['state']}:${task['error']}';
      if (_lastLoggedState != stateKey) {
        _lastLoggedState = stateKey;
        AppLogger.instance.info(
          'Update task state',
          source: 'update',
          data: {
            'taskId': task['taskId'],
            'state': task['state'],
            'progress': task['progress'],
            'error': task['error'],
          },
        );
        final error = task['error'];
        if (error is Map) {
          final warning = switch (error['code']) {
            'DOWNGRADE_REJECTED' => '安装包版本低于当前版本。如需降级，请先卸载原版本。',
            'INCOMPATIBLE_PACKAGE' => '安装包与当前应用环境不匹配，请确认下载地址。',
            'PACKAGE_HASH_MISMATCH' => '安装包 SHA-256 或文件大小校验失败，请重新下载。',
            _ => null,
          };
          if (warning != null) {
            unawaited(
              channel
                  .invokeMethod<void>('warnUpdate', warning)
                  .catchError((Object _) {}),
            );
          }
        }
        if (error is Map && error['code'] == 'UNSUPPORTED_PACKAGE_TYPE') {
          unawaited(
            channel.invokeMethod<void>('warnPackage').catchError((Object _) {}),
          );
        }
      }
      unawaited(
        channel.invokeMethod<void>('publish', task).catchError((Object error) {
          AppLogger.instance.warning(
            'Update notification unavailable',
            source: 'update',
          );
        }),
      );
    });
  }
}

class WindowsUpdatePlatform implements UpdatePlatform {
  static const requireSignature = bool.fromEnvironment(
    'APP_UPDATE_REQUIRE_SIGNATURE',
  );
  WindowsUpdatePlatform(UpdateJson info) : _info = info;
  final UpdateJson _info;
  static const _signers = String.fromEnvironment('APP_UPDATE_SIGNERS');
  List<String> get signers => _signers
      .split(',')
      .where((value) => RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(value))
      .toList();
  String storageKey(String executable) => sha256
      .convert(
        utf8.encode(
          jsonEncode([
            executable.toLowerCase(),
            info['appMode'],
            info['updateEnvironment'],
            info['updateChannel'],
            requireSignature,
          ]),
        ),
      )
      .toString()
      .substring(0, 20);

  String get _channel {
    const configured = String.fromEnvironment(
      'APP_UPDATE_CHANNEL',
      defaultValue: 'stable',
    );
    final environment = _info['updateEnvironment'] ?? 'production';
    return environment == 'production'
        ? configured
        : '$configured-$environment';
  }

  @override
  UpdateJson get info => {
    ..._info,
    'packageVerificationConfigured': !requireSignature || signers.isNotEmpty,
    'updateChannel': _channel,
  };
  @override
  bool get canInstall =>
      (_info['installationMode'] == 'installed' || kDebugMode) &&
      (!requireSignature || signers.isNotEmpty) &&
      _info['helperAvailable'] == true;
  Future<T?> _invoke<T>(String name, [Object? arguments]) async {
    try {
      return await NativeAppUpdate.channel.invokeMethod<T>(name, arguments);
    } on PlatformException catch (error) {
      throw UpdateFault(
        error.code,
        error.message ?? 'Native update operation failed',
      );
    }
  }

  @override
  Future<void> verifyInstaller(File file) async {
    if (!requireSignature) return;
    if (signers.isEmpty) {
      throw const UpdateFault(
        'UPDATE_NOT_CONFIGURED',
        'No trusted installer signing certificate is configured',
      );
    }
    await _invoke<void>('verify', {'path': file.path, 'signers': signers});
  }

  @override
  // A remembered microphone grant is not an active recording. Same-process
  // WebViews/windows are released by the application's normal exit sequence.
  Future<bool> isBusy() async => await _invoke<bool>('busy') != false;
  @override
  Future<int?> availableBytes(Directory directory) async {
    final bytes = await _invoke<int>('freeBytes', {
      'directory': directory.path,
    });
    AppLogger.instance.info(
      'Update disk space',
      source: 'update',
      data: {'availableBytes': bytes},
    );
    return bytes;
  }

  @override
  Future<void> handoff({
    required File file,
    required UpdateJson task,
    required Directory directory,
  }) async {
    if (!canInstall) {
      throw const UpdateFault(
        'UNSUPPORTED_INSTALL_MODE',
        'Direct updates require an installed application',
      );
    }
    AppLogger.instance.info(
      'Starting automatic installation',
      source: 'update.install',
      data: {'taskId': task['taskId'], 'verifySignature': requireSignature},
    );
    await _invoke<void>('handoff', {
      'path': file.path,
      'directory': directory.path,
      'sha256': task['sha256'],
      'signers': signers,
      'verifySignature': requireSignature,
      'taskId': task['taskId'],
    });
    // Includes installer startup / a possible system elevation prompt.
    final deadline = DateTime.now().add(const Duration(seconds: 60));
    try {
      while (DateTime.now().isBefore(deadline)) {
        if (await _invoke<bool>('handoffStatus') == true) {
          AppLogger.instance.info(
            'Update helper ready',
            source: 'update.install',
            data: {'taskId': task['taskId']},
          );
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      throw const UpdateFault(
        'HELPER_READY_TIMEOUT',
        'Installer did not start within 60 seconds',
        retryable: true,
      );
    } catch (error) {
      UpdateFault? startupFailure;
      if (error is UpdateFault && error.code == 'HELPER_EXITED') {
        final result = await installationResult(directory);
        if (['failed', 'cancelled'].contains(result?['state']) &&
            result?['code'] is String) {
          startupFailure = UpdateFault(
            result!['code'] as String,
            'Installer startup failed; the current application was kept running',
            retryable: true,
          );
        }
      }
      try {
        await _invoke<void>('cancelHandoff');
      } catch (_) {}
      if (startupFailure != null) throw startupFailure;
      rethrow;
    }
  }

  @override
  Future<void> exitApplication() async {
    await _invoke<void>('exit');
  }

  @override
  Future<UpdateJson?> installationResult(Directory directory) async {
    final status = await _invoke<String>('installationStatus');
    if (status == 'active') return {'state': 'active'};
    final file = File('${directory.path}/result.json');
    if (!await file.exists()) return null;
    return updateObject(jsonDecode(await file.readAsString()));
  }
}
