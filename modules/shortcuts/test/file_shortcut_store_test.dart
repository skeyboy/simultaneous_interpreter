import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_shortcuts/interpreter_shortcuts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  final stores = <FileShortcutStore>[];
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('shortcuts-store-');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('interpreter/windows'), (
          call,
        ) async {
          final path = (call.arguments as Map)['directory'];
          final temp = File('$path/shortcuts.json.tmp');
          final main = File('$path/shortcuts.json');
          if (await main.exists()) await main.copy('$path/shortcuts.json.bak');
          await main.writeAsBytes(await temp.readAsBytes(), flush: true);
          return null;
        });
  });
  tearDown(() async {
    for (final store in stores) {
      await store.close();
    }
    stores.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('interpreter/windows'),
          null,
        );
    await directory.delete(recursive: true);
  });
  FileShortcutStore store(String profile) {
    final value = FileShortcutStore(profile, directory: directory);
    stores.add(value);
    return value;
  }

  Map<String, Object?> state(int revision) => {
    'schemaVersion': 1,
    'revision': revision,
    'bindings': [],
  };
  test(
    'profile writes preserve other profiles and use independent revisions',
    () async {
      final a = store('builtin');
      await a.read();
      await a.write(state(4));
      await a.close();
      final b = store('origin:https://example.org');
      expect(await b.read(), null);
      await b.write(state(2));
      await b.close();
      final restored = store('builtin');
      expect((await restored.read())!['revision'], 4);
      final disk = jsonDecode(
        await File('${directory.path}/shortcuts.json').readAsString(),
      ) as Map;
      expect(disk['revision'], 2);
      expect((disk['profiles'] as List).length, 2);
    },
  );
  test('failed commit retains main file and snapshot revision', () async {
    final value = store('builtin');
    await value.read();
    await value.write(state(1));
    final before = await File('${directory.path}/shortcuts.json')
        .readAsString();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('interpreter/windows'),
          (_) async => throw PlatformException(code: 'DISK_FULL'),
        );
    await expectLater(value.write(state(2)), throwsA(isA<PlatformException>()));
    expect(
      await File('${directory.path}/shortcuts.json').readAsString(),
      before,
    );
  });
  test('corrupt main loads backup; unknown schema never falls back', () async {
    await File('${directory.path}/shortcuts.json').writeAsString('broken');
    await File('${directory.path}/shortcuts.json.bak').writeAsString(
      jsonEncode({'schemaVersion': 1, 'revision': 3, 'profiles': []}),
    );
    final recovered = store('builtin');
    expect(await recovered.read(), null);
    expect(recovered.recoveredFromBackup, true);
    await recovered.close();
    await File('${directory.path}/shortcuts.json')
        .writeAsString(jsonEncode({'schemaVersion': 9}));
    await expectLater(store('builtin').read(), throwsFormatException);
    expect(
      jsonDecode(
        await File('${directory.path}/shortcuts.json').readAsString(),
      )['schemaVersion'],
      9,
    );
  });
  test('external disk revision change rejects commit', () async {
    final value = store('builtin');
    await value.read();
    await value.write(state(1));
    final disk = jsonDecode(
      await File('${directory.path}/shortcuts.json').readAsString(),
    ) as Map;
    disk['revision'] = 99;
    await File('${directory.path}/shortcuts.json')
        .writeAsString(jsonEncode(disk));
    await expectLater(value.write(state(2)), throwsStateError);
  });
}
