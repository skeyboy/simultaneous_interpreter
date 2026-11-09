import 'dart:io';

Future<void> main() async {
  final root = File.fromUri(Platform.script).parent.parent.path;
  for (final package in ['modules/localization', 'apps/desktop']) {
    final process = await Process.start(
      Platform.resolvedExecutable,
      package == 'modules/localization'
          ? ['run', 'slang']
          : ['run', 'build_runner', 'build'],
      workingDirectory: '$root/$package',
      mode: ProcessStartMode.inheritStdio,
    );
    final code = await process.exitCode;
    if (code != 0) exit(code);
  }
}

