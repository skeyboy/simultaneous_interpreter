import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';
import 'package:interpreter_app_update/interpreter_app_update.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:test/test.dart';

import 'support/fake_update_platform.dart';

Matcher fault(String code) =>
    isA<UpdateFault>().having((fault) => fault.code, 'code', code);

class Fixture {
  final bytes = utf8.encode('MZ complete release package for transport tests.');
  late Directory directory;
  late HttpServer server;
  late KeyPair key;
  late UpdateTrust trust;
  late AppUpdateService service;
  final platform = FakePlatform();
  String etag = '"immutable"';
  bool forbidden = false;
  String rangeMode = 'full';
  String fileName = 'setup.exe';
  final ranges = <String?>[];
  Completer<void>? holdDownload;
  Future<void> start() async {
    directory = await Directory.systemTemp.createTemp('app-update-test-');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      request.response.headers.set(HttpHeaders.etagHeader, etag);
      if (request.method == 'HEAD') {
        request.response.contentLength = bytes.length;
        await request.response.close();
        return;
      }
      ranges.add(request.headers.value(HttpHeaders.rangeHeader));
      if (forbidden) {
        request.response.statusCode = 403;
      } else {
        final range = request.headers.value(HttpHeaders.rangeHeader);
        if (range == null && holdDownload != null) {
          try {
            request.response.bufferOutput = false;
            request.response.contentLength = bytes.length;
            request.response.add(bytes.take(10).toList());
            await request.response.flush();
            await holdDownload!.future;
            request.response.add(bytes.sublist(10));
            await request.response.close();
          } on IOException {
            // The crash test intentionally terminates the receiving process.
          }
          return;
        }
        if (range != null && rangeMode == 'rejectOnce') {
          request.response.statusCode = 416;
        } else if (range != null && ['resume', 'invalid'].contains(rangeMode)) {
          final offset = int.parse(RegExp(r'\d+').firstMatch(range)![0]!);
          request.response.statusCode = 206;
          request.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes ${rangeMode == 'invalid' ? 0 : offset}-${bytes.length - 1}/${bytes.length}',
          );
          request.response.add(bytes.sublist(offset));
        } else {
          request.response.add(bytes);
        }
      }
      await request.response.close();
    });
    key = await Ed25519().newKeyPairFromSeed(List.filled(32, 7));
    final public = await key.extractPublicKey() as SimplePublicKey;
    trust = UpdateTrust(
      publicKeys: {'test': public.bytes},
      downloadHosts: {'127.0.0.1'},
      allowLoopbackHttpForTests: true,
    );
    service = createService();
    await service.start();
  }

  AppUpdateService createService() => AppUpdateService(
    platform: platform,
    trust: trust,
    store: UpdateStore(directory),
  );
  String get url => 'http://127.0.0.1:${server.port}/$fileName?token=secret';
  Future<UpdateJson> manifest({
    UpdateJson changes = const {},
    String? source,
  }) async {
    final data = {
      'schemaVersion': 1,
      'releaseId': 'arm64-2',
      'appId': 'simultaneous_interpreter',
      'channel': 'stable',
      'appMode': 'release',
      'platform': 'windows',
      'arch': 'arm64',
      'packageLayout': 'arm64',
      'packageType': 'inno-exe',
      'version': '1.1.0',
      'buildNumber': 2,
      'releaseSequence': 2,
      'minOsBuildX64': 17763,
      'minOsBuildArm64': 22000,
      'minBridgeProtocolVersion': 1,
      'sizeBytes': bytes.length,
      'sha256': sha256.convert(bytes).toString(),
      'expiresAt': '2099-01-01T00:00:00Z',
      ...changes,
    };
    final payload = utf8.encode(source ?? jsonEncode(data));
    final signature = await Ed25519().sign(payload, keyPair: key);
    return {
      'keyId': 'test',
      'payloadBase64': base64Encode(payload),
      'signatureBase64': base64Encode(signature.bytes),
    };
  }

  Future<UpdateJson> download({
    UpdateJson changes = const {},
    String? operation,
  }) async => updateObject(
    await service.call({
      'url': url,
      'key': 'v1.1.0',
      'signedManifest': await manifest(changes: changes),
      if (operation != null) 'operationId': operation,
    }, canControl: true),
  );
  Future<UpdateJson> state(String target) async {
    bool matches(UpdateJson value) =>
        value['state'] == target &&
        !(target == 'readyToInstall' &&
            platform.busy &&
            value['error'] == null);
    if (service.snapshot != null && matches(service.snapshot!))
      return service.snapshot!;
    return service.events
        .firstWhere(matches)
        .timeout(const Duration(seconds: 10));
  }

  Future<void> close() async {
    await service.close();
    await server.close(force: true);
    await directory.delete(recursive: true);
  }
}

void main() {
  late Fixture f;
  setUp(() async {
    f = Fixture();
    await f.start();
  });
  tearDown(() async {
    await f.close();
  });

  test('killed process resumes its real HTTP partial with the original operation ID and installs', () async {
    await f.service.close();
    f.trust = UpdateTrust(
      publicKeys: {},
      downloadHosts: {'127.0.0.1'},
      allowUnsignedReleases: true,
      allowLoopbackHttpForTests: true,
    );
    f.holdDownload = Completer<void>();
    f.rangeMode = 'resume';
    final config = (await Isolate.packageConfig)!.toFilePath();
    final child = await Process.start(Platform.resolvedExecutable, [
      '--packages=$config',
      File('test/support/crash_download_worker.dart').absolute.path,
      f.directory.path,
      f.url,
    ]);
    final stderr = StringBuffer();
    final errors = child.stderr.transform(utf8.decoder).forEach(stderr.write);
    final lines = <String>[];
    final output = StreamIterator(
      child.stdout.transform(utf8.decoder).transform(const LineSplitter()),
    );
    Future<void> waitForSignal(String signal, Duration timeout) async {
      final watch = Stopwatch()..start();
      String diagnostics() =>
          'stdout=$lines; stderr=$stderr; HTTP ranges=${f.ranges}';
      while (true) {
        final remaining = timeout - watch.elapsed;
        if (remaining <= Duration.zero) {
          throw StateError('Worker $signal timed out: ${diagnostics()}');
        }
        final hasLine = await output.moveNext().timeout(
          remaining,
          onTimeout: () =>
              throw StateError('Worker $signal timed out: ${diagnostics()}'),
        );
        if (!hasLine) {
          final code = await child.exitCode;
          await errors;
          throw StateError(
            'Worker exited ($code) before $signal: ${diagnostics()}',
          );
        }
        lines.add(output.current);
        if (output.current == signal) return;
      }
    }

    try {
      // Cold Dart compilation precedes main(), especially on loaded CI hosts.
      // Bound it separately so it cannot consume the HTTP checkpoint budget.
      await waitForSignal('worker-started', const Duration(minutes: 2));
      await waitForSignal('checkpoint', const Duration(seconds: 20));
      expect(child.kill(ProcessSignal.sigkill), true);
      await child.exitCode;
      await errors;
      expect(stderr.toString(), isEmpty);
      final persisted = jsonDecode(
        await File('${f.directory.path}/state.json').readAsString(),
      ) as Map;
      expect(persisted['task']['state'], 'downloading');
      final taskId = persisted['task']['taskId'];
      final partial = File('${f.directory.path}/$taskId/setup.exe.part');
      expect(await partial.length(), 10);
      f.holdDownload!.complete();
      f.service = f.createService();
      await f.service.start();
      expect(f.service.snapshot!['state'], 'paused');
      await f.service.call({
        'url': f.url,
        'key': '2.3.2',
        'operationId': 'forced-download',
      }, canControl: true);
      await f.state('readyToInstall');
      expect(f.service.snapshot!['taskId'], taskId);
      expect(f.ranges, [null, 'bytes=10-']);
      expect(
        await File('${partial.parent.path}/setup.exe').readAsBytes(),
        f.bytes,
      );
      f.platform.busy = false;
      await f.state('installerLaunched');
      expect(f.platform.handoffs, 1);
    } finally {
      child.kill();
      await child.exitCode;
      await output.cancel();
      await errors;
      if (!f.holdDownload!.isCompleted) f.holdDownload!.complete();
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  for (final unsigned in [true, false]) {
    for (final reuseOperation in [true, false]) {
      test(
        'restart resumes ${unsigned ? 'URL' : 'signed'} task with ${reuseOperation ? 'replayed' : 'new'} operation',
        () async {
          if (unsigned) {
            await f.service.close();
            f.trust = UpdateTrust(
              publicKeys: {},
              downloadHosts: {'127.0.0.1'},
              allowUnsignedReleases: true,
              allowLoopbackHttpForTests: true,
            );
            f.service = f.createService();
            await f.service.start();
          }
          final request = <String, Object?>{
            'url': f.url,
            'key': '1.1.0',
            'operationId': 'download-click',
            if (!unsigned) 'signedManifest': await f.manifest(),
          };
          final task = updateObject(
            await f.service.call(request, canControl: true),
          );
          await f.service.call({
            'action': 'pause',
            'taskId': task['taskId'],
          }, canControl: true);
          await f.service.close();
          final partial = File(
            '${f.directory.path}/${task['taskId']}/setup.exe.part',
          );
          await partial.parent.create(recursive: true);
          await partial.writeAsBytes(f.bytes.take(10).toList(), flush: true);
          // Reproduce a process dying after a checkpoint with stale UI counters.
          final stateFile = File('${f.directory.path}/state.json');
          final saved = jsonDecode(await stateFile.readAsString()) as Map;
          saved['task']['state'] = 'downloading';
          saved['task']['downloadedBytes'] = 999;
          saved['task']['progress'] = 88.0;
          saved['task']['bytesPerSecond'] = 123;
          saved['etag'] = '"immutable"';
          await stateFile.writeAsString(jsonEncode(saved), flush: true);
          f.service = f.createService();
          await f.service.start();
          expect(f.service.snapshot!['state'], 'paused');
          expect(f.service.snapshot!['downloadedBytes'], 10);
          final before = f.ranges.length;
          f.rangeMode = 'resume';
          final resumed = updateObject(
            await f.service.call({
              ...request,
              if (!reuseOperation) 'operationId': 'retry-click',
            }, canControl: true),
          );
          expect(resumed['taskId'], task['taskId']);
          expect(resumed['state'], isNot('paused'));
          final ready = await f.state('readyToInstall');
          expect(ready['progress'], 100);
          expect(f.ranges.skip(before), contains('bytes=10-'));
          expect(
            await File('${partial.parent.path}/setup.exe').readAsBytes(),
            f.bytes,
          );
        },
      );
    }
  }

  test(
    'startup recalculates paused progress from the surviving partial file',
    () async {
      final task = await f.download();
      await f.service.call({
        'action': 'pause',
        'taskId': task['taskId'],
      }, canControl: true);
      await f.service.close();
      final partial = File(
        '${f.directory.path}/${task['taskId']}/setup.exe.part',
      );
      await partial.parent.create(recursive: true);
      await partial.writeAsBytes(f.bytes.take(10).toList(), flush: true);
      f.service = f.createService();
      await f.service.start();
      expect(
        f.service.snapshot!['progress'],
        closeTo(1000 / f.bytes.length, .0001),
      );
      expect(f.service.snapshot!['bytesPerSecond'], isNull);
      expect(f.service.snapshot!['etaSeconds'], isNull);
    },
  );

  test('download automatically verifies, installs and restarts without a Web install command', () async {
    f.platform.busy = false;
    final initial = await f.download();
    final ready = await f.state('readyToInstall');
    expect(initial['taskId'], ready['taskId']);
    expect(ready['progress'], 100);
    expect(ready['key'], '1.1.0');
    expect(f.platform.handoffs, 0);
    await f.state('installerLaunched');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(f.platform.handoffs, 1);
    expect(f.platform.exits, 1);
    expect(f.platform.verifications, 2);
    final disk = await File('${f.directory.path}/state.json').readAsString();
    expect(disk, isNot(contains('token=secret')));
  });

  test(
    'restarting resumes automatic installation of a verified ready package',
    () async {
      await f.download();
      await f.state('readyToInstall');
      await f.service.close();
      f.platform.busy = false;
      f.service = f.createService();
      await f.service.start();
      await f.state('installerLaunched');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(f.platform.handoffs, 1);
      expect(f.platform.exits, 1);
    },
  );

  test('native busy state delays installation and retries without any JS confirmation', () async {
    await f.download();
    await f.service.events
        .firstWhere(
          (task) =>
              task['error'] is Map &&
              (task['error'] as Map)['code'] == 'APP_BUSY',
        )
        .timeout(const Duration(seconds: 10));
    expect(f.platform.handoffs, 0);
    final waiting = f.service.snapshot!;
    await expectLater(
      f.service.call({
        'action': 'install',
        'taskId': waiting['taskId'],
        'key': waiting['key'],
      }, canControl: true),
      throwsA(fault('APP_BUSY')),
    );
    f.platform.busy = false;
    await f.state('installerLaunched');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(f.platform.handoffs, 1);
  });

  test(
    'cancel while waiting for native idle stops the automatic install timer',
    () async {
      final task = await f.download();
      await f.state('readyToInstall');
      await f.service.call({
        'action': 'cancel',
        'taskId': task['taskId'],
      }, canControl: true);
      f.platform.busy = false;
      await Future<void>.delayed(const Duration(milliseconds: 2200));
      expect(f.service.snapshot!['state'], 'cancelled');
      expect(f.platform.handoffs, 0);
    },
  );

  test(
    'unsupported installation mode fails without a helper handoff',
    () async {
      f.platform.canInstall = false;
      await f.download();
      expect(
        (await f.state('failed'))['error'],
        containsPair('code', 'UNSUPPORTED_INSTALL_MODE'),
      );
      expect(f.platform.handoffs, 0);
    },
  );

  test('legacy defer cannot disable automatic installation', () async {
    final task = await f.download();
    await f.state('readyToInstall');
    await expectLater(
      f.service.call({
        'action': 'defer',
        'taskId': task['taskId'],
      }, canControl: true),
      throwsA(fault('AUTO_INSTALL_ENABLED')),
    );
  });

  test(
    'idempotent retry returns same task and rejects a changed request',
    () async {
      final first = await f.download(operation: 'click-1');
      final again = await f.download(operation: 'click-1');
      expect(again['taskId'], first['taskId']);
      await expectLater(
        f.service.call({
          'url': f.url,
          'key': '1.1.0',
          'operationId': 'click-1',
          'signedManifest': await f.manifest(),
        }, canControl: true),
        throwsA(fault('INVALID_REQUEST')),
      );
    },
  );

  test(
    'busy, wrong version, and secondary-window install requests are rejected',
    () async {
      final task = await f.download();
      await f.state('readyToInstall');
      final request = {
        'action': 'install',
        'taskId': task['taskId'],
        'key': '1.1.0',
      };
      await expectLater(
        f.service.call(request, canControl: false),
        throwsA(fault('FORBIDDEN')),
      );
      await expectLater(
        f.service.call({...request, 'key': '2.0.0'}, canControl: true),
        throwsA(fault('INVALID_REQUEST')),
      );
      f.platform.busy = true;
      await expectLater(
        f.service.call(request, canControl: true),
        throwsA(fault('APP_BUSY')),
      );
      expect(f.service.snapshot!['state'], 'readyToInstall');
    },
  );

  test('tampered and cross-platform manifests are rejected before a network request', () async {
    final manifest = await f.manifest();
    manifest['payloadBase64'] = base64Encode(utf8.encode('{}'));
    await expectLater(
      f.service.call({
        'url': f.url,
        'key': '1.1.0',
        'signedManifest': manifest,
      }, canControl: true),
      throwsA(fault('INVALID_MANIFEST_SIGNATURE')),
    );
    await expectLater(
      f.download(changes: {'platform': 'android'}),
      throwsA(fault('INCOMPATIBLE_PACKAGE')),
    );
    expect(f.ranges, isEmpty);
  });

  test(
    'valid signatures do not permit duplicate JSON keys or expired manifests',
    () async {
      await expectLater(
        UpdateManifest.verify(
          await f.manifest(source: '{"schemaVersion":1,"schemaVersion":1}'),
          f.trust,
          hostInfo,
        ),
        throwsA(fault('INVALID_MANIFEST_SIGNATURE')),
      );
      await expectLater(
        f.download(changes: {'expiresAt': '2020-01-01T00:00:00Z'}),
        throwsA(fault('MANIFEST_EXPIRED')),
      );
    },
  );

  test(
    'only signed newer releases and approved origins can create a task',
    () async {
      await expectLater(
        f.download(changes: {'releaseSequence': 1}),
        throwsA(fault('DOWNGRADE_REJECTED')),
      );
      await expectLater(
        f.service.call({
          'url': 'file:///C:/test.exe',
          'key': '1.1.0',
        }, canControl: true),
        throwsA(fault('UNTRUSTED_SOURCE')),
      );
      await expectLater(
        f.service.call({'url': f.url, 'key': '1.1.0'}, canControl: true),
        throwsA(fault('RELEASE_METADATA_REQUIRED')),
      );
    },
  );

  test(
    'corrupt content and invalid installer signature never become installable',
    () async {
      await f.download(changes: {'sha256': '0' * 64});
      expect(
        (await f.state('failed'))['error'],
        containsPair('code', 'PACKAGE_HASH_MISMATCH'),
      );
      expect(f.platform.handoffs, 0);
      expect(f.platform.verifications, 0);
    },
  );

  test('package signature failure is an asynchronous terminal error', () async {
    f.platform.invalidInstaller = true;
    await f.download();
    expect(
      (await f.state('failed'))['error'],
      containsPair('code', 'PACKAGE_SIGNATURE_INVALID'),
    );
  });

  test('expired URL pauses and can resume with a fresh URL', () async {
    f.forbidden = true;
    final task = await f.download();
    expect(
      (await f.state('paused'))['error'],
      containsPair('code', 'DOWNLOAD_URL_EXPIRED'),
    );
    f.forbidden = false;
    await f.service.call({
      'action': 'resume',
      'taskId': task['taskId'],
      'url': f.url,
    }, canControl: true);
    await f.state('readyToInstall');
  });

  test(
    'cancelled release can be downloaded again without allowing a downgrade',
    () async {
      final task = await f.download();
      await f.state('readyToInstall');
      await f.service.call({
        'action': 'cancel',
        'taskId': task['taskId'],
      }, canControl: true);
      final next = await f.download();
      expect(next['taskId'], isNot(task['taskId']));
      await f.state('readyToInstall');
    },
  );

  test('HTTP 200 replaces partial content instead of appending it', () async {
    final file = File('${f.directory.path}/partial');
    await file.writeAsBytes(f.bytes.take(10).toList());
    await UpdateDownload(f.trust).run(
      url: Uri.parse(f.url),
      file: file,
      size: f.bytes.length,
      etag: '"immutable"',
      onProgress: (_, _) {},
    );
    expect(f.ranges.single, 'bytes=10-');
    expect(await file.readAsBytes(), f.bytes);
  });

  for (final mode in ['resume', 'rejectOnce', 'invalid']) {
    test('HTTP Range $mode maintains complete-file integrity', () async {
      f.rangeMode = mode;
      final file = File('${f.directory.path}/partial');
      await file.writeAsBytes(f.bytes.take(10).toList());
      final operation = UpdateDownload(f.trust).run(
        url: Uri.parse(f.url),
        file: file,
        size: f.bytes.length,
        etag: '"immutable"',
        onProgress: (_, _) {},
      );
      if (mode == 'invalid') {
        await expectLater(
          operation,
          throwsA(fault('INVALID_DOWNLOAD_RESPONSE')),
        );
      } else {
        await operation;
        expect(await file.readAsBytes(), f.bytes);
        expect(
          f.ranges,
          mode == 'rejectOnce' ? ['bytes=10-', null] : ['bytes=10-'],
        );
      }
    });
  }
  test(
    'immediate pause cancels a queued worker and resumes explicitly',
    () async {
      final task = await f.download();
      await f.service.call({
        'action': 'pause',
        'taskId': task['taskId'],
      }, canControl: true);
      expect(f.service.snapshot!['state'], 'paused');
      await f.service.call({
        'action': 'resume',
        'taskId': task['taskId'],
        'url': f.url,
      }, canControl: true);
      await f.state('readyToInstall');
    },
  );
  test('a ready package modified before install is rejected', () async {
    final task = await f.download();
    await f.state('readyToInstall');
    await File('${f.directory.path}/${task['taskId']}/setup.exe')
        .writeAsBytes([0x4d, 0x5a, ...List.filled(f.bytes.length - 2, 0)]);
    f.platform.busy = false;
    await f.service.call({
      'action': 'install',
      'taskId': task['taskId'],
      'key': '1.1.0',
    }, canControl: true);
    expect(
      (await f.state('failed'))['error'],
      containsPair('code', 'PACKAGE_HASH_MISMATCH'),
    );
    expect(f.platform.handoffs, 0);
  });
  test('malformed persisted state is quarantined without failing application startup', () async {
    await f.service.close();
    await File('${f.directory.path}/state.json').writeAsString('{bad');
    f.service = f.createService();
    await f.service.start();
    expect(f.service.snapshot, isNull);
    expect(
      await f.directory
          .list()
          .where((file) => file.path.endsWith('.corrupt'))
          .length,
      1,
    );
  });
  test(
    'cancelled installer preserves a verified package for explicit retry',
    () async {
      final task = await f.download();
      await f.state('readyToInstall');
      f.platform.busy = false;
      await f.service.call({
        'action': 'install',
        'taskId': task['taskId'],
        'key': '1.1.0',
      }, canControl: true);
      await f.state('installerLaunched');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await f.service.close();
      f.platform.outcome = {'state': 'cancelled', 'code': 'INSTALL_CANCELLED'};
      f.service = f.createService();
      await f.service.start();
      expect(f.service.snapshot!['state'], 'readyToInstall');
      expect(
        f.service.snapshot!['error'],
        containsPair('code', 'INSTALL_CANCELLED'),
      );
      expect(f.platform.handoffs, 1);
    },
  );
  test('insufficient space rejects a release before downloading', () async {
    f.platform.diskBytes = 0;
    await expectLater(f.download(), throwsA(fault('DISK_SPACE_INSUFFICIENT')));
    expect(f.ranges, isEmpty);
  });
  test('pause cancels a long server-requested retry delay promptly', () async {
    final download = UpdateDownload(f.trust);
    final pending = download.waitForRetry(const Duration(seconds: 60));
    download.abort();
    await pending.timeout(const Duration(seconds: 1));
    expect(download.cancelled, isTrue);
  });
  test(
    'raw handlers preserve Android argument shape and return JSON directly',
    () async {
      final registry = BridgeRegistry();
      registerAppUpdateHandlers(
        registry,
        getVersion: () async => f.service.info,
        update: (data) => f.service.call(data, canControl: true),
      );
      final version = updateObject(
        await registry.dispatchJavaScriptHandler('getFlutterVersion', []),
      );
      expect(version['version'], '1.0.0');
      expect(version, isNot(contains('ok')));
      await expectLater(
        registry.dispatchJavaScriptHandler('appUpdate', []),
        throwsA(fault('INVALID_REQUEST')),
      );
      registry.dispose();
    },
  );

  test('URL-only mode downloads and installs without public keys, manifest or signature checks', () async {
    await f.service.close();
    f.trust = UpdateTrust(
      publicKeys: {},
      downloadHosts: {'127.0.0.1'},
      allowLoopbackHttpForTests: true,
      allowUnsignedReleases: true,
    );
    f.service = f.createService();
    await f.service.start();
    f.platform.busy = false;
    await f.service.call({'url': f.url, 'key': '2.3.2'}, canControl: true);
    await f.state('installerLaunched');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(f.platform.handoffs, 1);
    expect(f.platform.verifications, 0);
  });

  test('a helper startup failure does not report installerLaunched and retries the cached file', () async {
    await f.service.close();
    f.trust = UpdateTrust(
      publicKeys: {},
      downloadHosts: {'127.0.0.1'},
      allowLoopbackHttpForTests: true,
      allowUnsignedReleases: true,
    );
    f.service = f.createService();
    await f.service.start();
    f.platform.busy = false;
    f.platform.handoffError = const UpdateFault(
      'INSTALLER_LAUNCH_FAILED',
      'helper startup failed',
    );
    final states = <String>[];
    final subscription = f.service.events.listen(
      (state) => states.add(state['state'] as String),
    );
    final initial = updateObject(
      await f.service.call({'url': f.url, 'key': '2.3.2'}, canControl: true),
    );
    await f.state('failed');
    expect(states, isNot(contains('installerLaunched')));
    final downloads = f.ranges.length;
    f.platform.handoffError = null;
    await f.service.call({'url': f.url, 'key': '2.3.2'}, canControl: true);
    final launched = await f.state('installerLaunched');
    expect(launched['taskId'], initial['taskId']);
    expect(f.ranges.length, downloads);
    await subscription.cancel();
  });

  test('APK is downloaded unchanged and only rejected with a warning at installation', () async {
    await f.service.close();
    f.trust = UpdateTrust(
      publicKeys: {},
      downloadHosts: {'127.0.0.1'},
      allowLoopbackHttpForTests: true,
      allowUnsignedReleases: true,
    );
    f.service = f.createService();
    await f.service.start();
    f.fileName = 'pnuts.apk';
    await f.service.call({'url': f.url, 'key': '2.3.2'}, canControl: true);
    final failed = await f.state('failed');
    expect(failed['progress'], 100);
    expect(failed['error'], containsPair('code', 'UNSUPPORTED_PACKAGE_TYPE'));
    expect(
      await File('${f.directory.path}/${failed['taskId']}/pnuts.apk')
          .readAsBytes(),
      f.bytes,
    );
    expect(f.platform.handoffs, 0);
  });

  Future<void> useUrlMode() async {
    await f.service.close();
    f.trust = UpdateTrust(
      publicKeys: {},
      downloadHosts: {'127.0.0.1'},
      allowLoopbackHttpForTests: true,
      allowUnsignedReleases: true,
    );
    f.service = f.createService();
    await f.service.start();
  }

  test(
    'a new URL-only version replaces a paused old task without TASK_CONFLICT',
    () async {
      await useUrlMode();
      final old = updateObject(
        await f.service.call({'url': f.url, 'key': '2.3.2'}, canControl: true),
      );
      await f.service.call({
        'action': 'pause',
        'taskId': old['taskId'],
      }, canControl: true);
      final next = updateObject(
        await f.service.call({'url': f.url, 'key': '2.3.3'}, canControl: true),
      );
      expect(next['taskId'], isNot(old['taskId']));
      expect(next['key'], '2.3.3');
      await f.state('readyToInstall');
    },
  );
  test('same URL-only version resumes a persisted paused task from a plain Web download request', () async {
    await useUrlMode();
    final old = updateObject(
      await f.service.call({'url': f.url, 'key': '2.3.2'}, canControl: true),
    );
    await f.service.call({
      'action': 'pause',
      'taskId': old['taskId'],
    }, canControl: true);
    await f.service.close();
    f.service = f.createService();
    await f.service.start();
    final resumed = updateObject(
      await f.service.call({'url': f.url, 'key': '2.3.2'}, canControl: true),
    );
    expect(resumed['taskId'], old['taskId']);
    await f.state('readyToInstall');
  });
  test('a completed installer with a different Web/native version cannot keep blocking updates', () async {
    await useUrlMode();
    f.platform.busy = false;
    await f.service.call({'url': f.url, 'key': '2.3.2'}, canControl: true);
    await f.state('installerLaunched');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await f.service.close();
    f.platform.outcome = {'state': 'completed', 'code': 'OK'};
    f.service = f.createService();
    await f.service.start();
    expect(f.service.snapshot!['state'], 'installationCompleted');
    f.platform.busy = true;
    await f.service.call({'url': f.url, 'key': '2.3.3'}, canControl: true);
    await f.state('readyToInstall');
    expect(f.service.snapshot!['key'], '2.3.3');
  });

  test(
    'same version and URL with different SHA-256 replaces the cached package',
    () async {
      await useUrlMode();
      final request = {'url': f.url, 'key': '2.3.10'};
      final hash = sha256.convert(f.bytes).toString();
      await f.service.call({
        ...request,
        'sha256': hash.toUpperCase(),
      }, canControl: true);
      final original = await f.state('readyToInstall');
      expect(original['sha256'], hash);
      await f.service.close();
      f.service = f.createService();
      await f.service.start();
      await f.service.call({...request, 'sha256': '0' * 64}, canControl: true);
      final failed = await f.state('failed');
      expect(failed['taskId'], isNot(original['taskId']));
      expect(failed['error'], containsPair('code', 'PACKAGE_HASH_MISMATCH'));
      expect(f.platform.handoffs, 0);
      expect(f.ranges.length, 2);
    },
  );

  test(
    'same URL and size with new ETag cannot reuse a cached installer',
    () async {
      await useUrlMode();
      final request = {'url': f.url, 'key': '2.3.10'};
      await f.service.call(request, canControl: true);
      final original = await f.state('readyToInstall');
      f.etag = '"replaced"';
      f.bytes[3]++;
      await f.service.call(request, canControl: true);
      final next = await f.state('readyToInstall');
      expect(next['taskId'], isNot(original['taskId']));
      expect(next['sha256'], isNot(original['sha256']));
    },
  );

  test(
    'lower versions, invalid digests and conflicting manifests never download',
    () async {
      await expectLater(
        f.service.call({
          'key': '1.1.0',
          'url': f.url,
          'signedManifest': await f.manifest(),
          'sha256': 'f' * 64,
        }, canControl: true),
        throwsA(fault('PACKAGE_HASH_MISMATCH')),
      );
      await useUrlMode();
      f.platform.info['version'] = '2.3.10';
      await expectLater(
        f.service.call({'key': '2.3.9', 'url': f.url}, canControl: true),
        throwsA(fault('DOWNGRADE_REJECTED')),
      );
      await expectLater(
        f.service.call({
          'key': '2.3.11',
          'url': f.url,
          'sha256': 'bad',
        }, canControl: true),
        throwsA(fault('INVALID_REQUEST')),
      );
      expect(f.ranges, isEmpty);
    },
  );

  test(
    'manual downgrade allows the same target and operation ID again',
    () async {
      await useUrlMode();
      f.platform.busy = false;
      final request = {'url': f.url, 'key': '2.3.11', 'operationId': 'repeat'};
      await f.service.call(request, canControl: true);
      final original = await f.state('installerLaunched');
      await f.service.close();
      f.platform.outcome = {'state': 'completed'};
      f.platform.info['version'] = '2.3.11';
      f.service = f.createService();
      await f.service.start();
      expect(f.service.snapshot!['state'], 'installed');
      await f.service.call(request, canControl: true);
      await f.service.close();
      f.platform.info['version'] = '2.3.10';
      f.platform.busy = true;
      f.service = f.createService();
      await f.service.start();
      await f.service.call(request, canControl: true);
      final next = await f.state('readyToInstall');
      expect(next['taskId'], isNot(original['taskId']));
      expect(f.ranges.length, 2);
    },
  );

  test('successful install removes payloads, preserves diagnostics and deduplicates the same Web request', () async {
    await useUrlMode();
    f.platform.busy = false;
    final request = {'url': f.url, 'key': '2.3.7'};
    await f.service.call(request, canControl: true);
    await f.state('installerLaunched');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await f.service.close();
    final task = f.service.snapshot!;
    final directory = Directory('${f.directory.path}/${task['taskId']}');
    await File('${directory.path}/update_helper.exe').writeAsString('helper');
    await File('${directory.path}/setup.exe.part').writeAsString('partial');
    await File('${directory.path}/install.log').writeAsString('success');
    await File('${directory.path}/result.json')
        .writeAsString('{"state":"completed","code":"OK"}');
    f.platform.info['version'] = '2.3.7';
    f.platform.info['buildNumber'] = 47;
    f.platform.outcome = {'state': 'completed', 'code': 'OK'};
    f.service = f.createService();
    await f.service.start();
    expect(f.service.snapshot!['state'], 'installed');
    for (final name in ['setup.exe', 'setup.exe.part', 'update_helper.exe']) {
      expect(await File('${directory.path}/$name').exists(), false);
    }
    expect(await File('${directory.path}/install.log').exists(), true);
    expect(await File('${directory.path}/result.json').exists(), true);
    final requests = f.ranges.length;
    await f.service.call(request, canControl: true);
    expect(f.ranges.length, requests);
    expect(f.platform.handoffs, 1);
    expect(f.service.snapshot!['cleanupPending'], false);
  });

  test('cancelled installation retains the file for retry and performs no success cleanup', () async {
    await useUrlMode();
    f.platform.busy = false;
    await f.service.call({'url': f.url, 'key': '2.3.7'}, canControl: true);
    await f.state('installerLaunched');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await f.service.close();
    final task = f.service.snapshot!;
    f.platform.outcome = {'state': 'cancelled', 'code': 'INSTALL_CANCELLED'};
    f.service = f.createService();
    await f.service.start();
    expect(
      await File('${f.directory.path}/${task['taskId']}/setup.exe').exists(),
      true,
    );
    expect(f.service.snapshot!['state'], 'readyToInstall');
  });
}
