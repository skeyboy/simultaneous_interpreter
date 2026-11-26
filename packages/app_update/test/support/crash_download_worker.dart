import 'dart:async';
import 'dart:io';

import 'package:interpreter_app_update/interpreter_app_update.dart';

import 'fake_update_platform.dart' show FakePlatform;

Future<void> main(List<String> args) async {
  stdout.writeln('worker-started');
  final store = UpdateStore(Directory(args[0]));
  final service = AppUpdateService(
    platform: FakePlatform(),
    trust: UpdateTrust(
      publicKeys: {},
      downloadHosts: {'127.0.0.1'},
      allowUnsignedReleases: true,
      allowLoopbackHttpForTests: true,
    ),
    store: store,
  );
  service.events.listen((task) {
    stdout.writeln('task:${task['state']}:${(task['error'] as Map?)?['code']}');
  });
  await service.start();
  await service.call({
    'url': args[1],
    'key': '2.3.2',
    'operationId': 'forced-download',
  }, canControl: true);
  stdout.writeln('download-requested');
  var lastBytes = -1;
  while (true) {
    final task = service.snapshot;
    if (task != null) {
      final part = File('${args[0]}/${task['taskId']}/setup.exe.part');
      final bytes = await part.exists() ? await part.length() : 0;
      if (bytes != lastBytes) {
        lastBytes = bytes;
        stdout.writeln('partial-bytes:$bytes');
      }
      if (task['downloadedBytes'] == 10) {
        // No close/pause: the parent must kill this process to test recovery.
        stdout.writeln('checkpoint');
        await stdout.flush();
        await Completer<void>().future;
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}
