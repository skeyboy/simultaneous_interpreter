import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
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
  void setSession(WebBridgeSession? session) {
    if (identical(_session, session)) return;
    _session = session;
    _subscribed = false;
  }

  void _authorize() {
    final uri = DesktopWebRuntime.contentUri;
    final origins = const String.fromEnvironment('APP_UPDATE_WEB_ORIGINS')
        .split(',')
        .where((value) => value.isNotEmpty);
    if (uri == null ||
        (!DesktopWebRuntime.isBundledBusiness &&
            !(uri.scheme == 'https' && origins.contains(uri.origin)))) {
      throw const UpdateFault(
        'UNTRUSTED_SOURCE',
        'This document is not an authorized update client',
      );
    }
  }

  Future<UpdateJson> getVersion() async {
    // Version information is harmless and also needed by the existing demo.
    final result = updateObject(await channel.invokeMethod<Object?>('version'));
    final session = _session;
    if (session != null) await session.sendToJs(key: 'version', data: result);
    return result;
  }

  Future<Object?> update(Object? input) async {
    _authorize();
    final data = updateObject(input);
    if (data['action'] == null ||
        data['action'] == 'download' ||
        data['action'] == 'resume') {
      _subscribed =
          true; // Existing Android-style callers already listen for progress.
    }
    if (data['action'] == 'subscribe') _subscribed = true;
    if (data['action'] == 'unsubscribe') _subscribed = false;
    try {
      return await channel.invokeMethod<Object?>('call', data);
    } on PlatformException catch (error) {
      throw UpdateFault(error.code, error.message ?? 'Update request failed');
    }
  }

  Future<void> _send(UpdateJson task) async {
    final session = _session;
    if (session == null) return;
    try {
      _authorize();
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
      '${platform.info['appMode']}/${sha256.convert(utf8.encode(Platform.resolvedExecutable.toLowerCase())).toString().substring(0, 16)}',
    );
    service = AppUpdateService(
      platform: platform,
      trust: trust,
      store: UpdateStore(root),
    );
    await service!.start();
    service!.events.listen((task) {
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
  WindowsUpdatePlatform(UpdateJson info) : _info = info;
  final UpdateJson _info;
  static const _signers = String.fromEnvironment('APP_UPDATE_SIGNERS');
  List<String> get signers => _signers
      .split(',')
      .where((value) => RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(value))
      .toList();
  @override
  UpdateJson get info => {
    ..._info,
    'packageVerificationConfigured': signers.isNotEmpty,
    'updateChannel': const String.fromEnvironment(
      'APP_UPDATE_CHANNEL',
      defaultValue: 'stable',
    ),
  };
  @override
  bool get canInstall =>
      _info['installationMode'] == 'installed' &&
      signers.isNotEmpty &&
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
    if (signers.isEmpty) {
      throw const UpdateFault(
        'UPDATE_NOT_CONFIGURED',
        'No trusted installer signing certificate is configured',
      );
    }
    await _invoke<void>('verify', {'path': file.path, 'signers': signers});
  }

  @override
  Future<bool> isBusy() async =>
      DesktopWebRuntime.updateMediaDocuments.isNotEmpty ||
      await _invoke<bool>('busy') != false;
  @override
  Future<int?> availableBytes(Directory directory) =>
      _invoke<int>('freeBytes', {'directory': directory.path});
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
    await _invoke<void>('handoff', {
      'path': file.path,
      'directory': directory.path,
      'sha256': task['sha256'],
      'signers': signers,
      'taskId': task['taskId'],
    });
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
