import 'dart:io';

Future<void> main() async {
  final root = File.fromUri(Platform.script).parent.parent.path;
  final flutter = Platform.isWindows ? 'flutter.bat' : 'flutter';
  // Match CI's pwsh host when available. Launching Windows PowerShell from a
  // PowerShell 7 environment can break module autoloading (e.g. Get-FileHash).
  // Keep the inbox shell as a fallback for Windows machines without pwsh.
  final powershell =
      Platform.isWindows &&
          Process.runSync('where.exe', ['pwsh.exe']).exitCode == 0
      ? 'pwsh.exe'
      : 'powershell.exe';
  if (Platform.isWindows) stdout.writeln('PowerShell checks: $powershell');
  final checks = <(String, List<String>, String)>[
    (flutter, ['analyze', '--no-pub'], root),
    (Platform.resolvedExecutable, ['test'], '$root/modules/web_bridge'),
    (
      Platform.resolvedExecutable,
      ['test'],
      '$root/modules/web_bridge_generator',
    ),
    (Platform.resolvedExecutable, ['test'], '$root/modules/web_server'),
    (Platform.resolvedExecutable, ['test'], '$root/packages/app_update'),
    ('node', ['tool/test_app_update_client.cjs'], root),
    ('node', ['tool/test_app_update_demo.cjs'], root),
    (flutter, ['test', '--no-pub'], '$root/modules/interpretation'),
    (flutter, ['test', '--no-pub'], '$root/modules/logging'),
    (flutter, ['test', '--no-pub'], '$root/modules/shortcuts'),
    (flutter, ['test', '--no-pub'], '$root/apps/desktop'),
    ('node', ['tool/test_bridge.cjs'], root),
    ('node', ['tool/test_web_assets.cjs'], root),
    ('node', ['tool/test_web_script_policy.cjs'], root),
    ('node', ['tool/test_jenkins_records.cjs'], root),
    ('node', ['--test', 'tool/test_environment.cjs'], root),
    ('node', ['tool/test_generated_sources.cjs'], root),
    ('node', ['tool/test_web_build_cache.cjs'], root),
    ('node', ['tool/test_web_cache_integration.cjs'], root),
    ('node', ['tool/test_web_context_menu.cjs'], root),
    ('node', ['tool/test_pe_dependencies.cjs'], root),
    ('node', ['tool/test_window_drag.cjs'], root),
    ('node', ['tool/test_microphone_demo.cjs'], root),
    ('node', ['tool/test_shortcut_demo.cjs'], root),
    ('node', ['tool/test_shortcuts.cjs'], root),
    ('node', ['tool/test_web_shortcut_demo.cjs'], root),
    if (Platform.isWindows)
      (
        powershell,
        [
          '-NoProfile',
          '-ExecutionPolicy',
          'Bypass',
          '-File',
          'tool/test_debug_asset_sync.ps1',
        ],
        root,
      ),
    if (Platform.isWindows)
      (
        powershell,
        [
          '-NoProfile',
          '-ExecutionPolicy',
          'Bypass',
          '-File',
          'tool/test_runtime_test_port.ps1',
        ],
        root,
      ),
    if (Platform.isWindows)
      (
        powershell,
        [
          '-NoProfile',
          '-ExecutionPolicy',
          'Bypass',
          '-File',
          'tool/test_jenkins_web_environment.ps1',
        ],
        root,
      ),
    if (Platform.isWindows)
      (
        powershell,
        [
          '-NoProfile',
          '-ExecutionPolicy',
          'Bypass',
          '-File',
          'tool/test_jenkins_merge.ps1',
        ],
        root,
      ),
    if (Platform.isWindows)
      (
        powershell,
        [
          '-NoProfile',
          '-ExecutionPolicy',
          'Bypass',
          '-File',
          'tool/test_jenkins_public_url.ps1',
        ],
        root,
      ),
    if (Platform.isWindows)
      (
        powershell,
        [
          '-NoProfile',
          '-ExecutionPolicy',
          'Bypass',
          '-File',
          'tool/test_package_preflight.ps1',
        ],
        root,
      ),
    if (Platform.isWindows)
      (
        powershell,
        [
          '-NoProfile',
          '-ExecutionPolicy',
          'Bypass',
          '-File',
          'tool/test_universal_payload.ps1',
        ],
        root,
      ),
    if (Platform.isWindows)
      (
        powershell,
        [
          '-NoProfile',
          '-ExecutionPolicy',
          'Bypass',
          '-File',
          'tool/test_package_version.ps1',
        ],
        root,
      ),
    if (Platform.isWindows)
      (
        powershell,
        [
          '-NoProfile',
          '-ExecutionPolicy',
          'Bypass',
          '-File',
          'tool/test_inno_setup.ps1',
        ],
        root,
      ),
    if (Platform.isWindows)
      (
        powershell,
        [
          '-NoProfile',
          '-ExecutionPolicy',
          'Bypass',
          '-File',
          'tool/test_build_performance.ps1',
        ],
        root,
      ),
    ('node', ['tool/test_i18n.cjs'], root),
    for (final name in [
      'bridge.js',
      'app_update_smoke.js',
      'app_update_demo.js',
      'app.js',
      'window_demo.js',
      'microphone_demo.js',
      'shortcut_demo.js',
      'shortcuts.js',
      'web_shortcut_demo.js',
      'i18n.js',
      'locales.g.js',
    ])
      ('node', ['--check', 'apps/desktop/assets/web/$name'], root),
  ];
  for (final (executable, arguments, directory) in checks) {
    final process = await Process.start(
      executable,
      arguments,
      workingDirectory: directory,
      mode: ProcessStartMode.inheritStdio,
      runInShell: Platform.isWindows && executable.endsWith('.bat'),
    );
    final code = await process.exitCode;
    if (code != 0) exit(code);
  }
}
