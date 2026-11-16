import 'dart:io';

Future<void> main() async {
  final root = File.fromUri(Platform.script).parent.parent.path;
  final web = await Process.start(
    'node',
    ['tool/generate_web_i18n.cjs'],
    workingDirectory: root,
    mode: ProcessStartMode.inheritStdio,
  );
  final webCode = await web.exitCode;
  if (webCode != 0) exit(webCode);
  for (final package in [
    'modules/localization',
    'modules/interpretation',
    'modules/shortcuts',
    'apps/desktop',
  ]) {
    final watch = Stopwatch()..start();
    final process = await Process.start(
      Platform.resolvedExecutable,
      package == 'modules/localization'
          ? ['run', 'slang']
          : ['run', 'build_runner', 'build'],
      workingDirectory: '$root/$package',
      mode: ProcessStartMode.inheritStdio,
    );
    final code = await process.exitCode;
    stdout.writeln(
      '[timing] generate $package: ${watch.elapsedMilliseconds / 1000}s',
    );
    if (code != 0) exit(code);
  }
}
