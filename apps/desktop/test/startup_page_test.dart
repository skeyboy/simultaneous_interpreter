import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:simultaneous_interpreter/src/startup_page.dart';

void main() {
  late Directory directory;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('startup-page-test-');
  });
  tearDown(() => directory.delete(recursive: true));

  Future<String?> read() => readStartupUrl(executableDirectory: directory);
  Future<void> write(Object? value) =>
      File('${directory.path}/startup.json').writeAsString(jsonEncode(value));

  test(
    'missing, null and empty URL preserve the bundled page default',
    () async {
      expect(await read(), isNull);
      for (final value in [
        <String, Object?>{},
        {'url': null},
        {'url': '  '},
      ]) {
        await write(value);
        expect(await read(), isNull);
      }
    },
  );

  test('package URL preserves path, query and fragment', () async {
    await write({
      'url': ' http://192.168.0.15:8081/interpreter?a=1&b=中文#part ',
    });
    expect(
      await read(),
      Uri.parse(
        'http://192.168.0.15:8081/interpreter?a=1&b=中文#part',
      ).toString(),
    );
  });

  test(
    'invalid configuration fails instead of silently loading assets',
    () async {
      for (final value in [
        [],
        {'url': 123},
        {'url': 'file:///C:/index.html'},
        {'url': 'http://localhost:0'},
        {'url': 'https://user:password@example.com'},
      ]) {
        await write(value);
        await expectLater(read(), throwsFormatException);
      }
      await File('${directory.path}/startup.json').writeAsString('{broken');
      await expectLater(read(), throwsFormatException);
    },
  );
}
