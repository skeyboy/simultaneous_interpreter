import 'package:interpreter_logging/logging.dart';

import 'dart:io';

import 'platform/windows/native_shortcut_transport.dart';

import 'package:interpreter_web_server/interpreter_web_server.dart';
import 'package:interpreter_webview/interpreter_webview.dart';

import 'web_page_url.dart';

/// Host-owned initialization for local files or a web URL.
class DesktopRuntime {
  final LocalWebServer server = LocalWebServer();
  bool _webviewReady = false;
  bool _closed = false;
  Future<void> _initialize() async {
    if (_closed) throw StateError('Runtime closed');
    if (!_webviewReady) {
      await DesktopWebRuntime.initialize();
      _webviewReady = true;
    }
    if (_closed) throw StateError('Runtime closed');
  }

  Future<void> startUrl(String address) async {
    DesktopWebRuntime.isBundledDemo = false;
    final uri = parseWebPageUrl(address);
    await _initialize();
    DesktopWebRuntime.contentUri = uri;
    await NativeShortcutTransport.instance.activateProfile(
      'origin:${uri.origin}',
    );
    AppLogger.instance.info('Web URL ready', source: 'runtime');
  }

  Future<void> start(String? folder) async {
    AppLogger.instance.info('Starting local web runtime', source: 'runtime');
    await _initialize();
    const configured = String.fromEnvironment('WEB_ROOT');
    final bundled =
        '${File(Platform.resolvedExecutable).parent.path}/data/flutter_assets/assets/web';
    final directory = folder ?? (configured.isEmpty ? bundled : configured);
    final origin = await server.start(directory: directory);
    if (_closed) {
      await server.stop();
      throw StateError('Runtime closed');
    }
    DesktopWebRuntime.contentUri = origin.resolve('index.html');
    DesktopWebRuntime.isBundledDemo =
        await Directory(bundled).exists() &&
        (await Directory(directory).resolveSymbolicLinks()).toLowerCase() ==
            (await Directory(bundled).resolveSymbolicLinks()).toLowerCase();
    await NativeShortcutTransport.instance.activateProfile(
      DesktopWebRuntime.isBundledDemo
          ? 'builtin'
          : 'directory:${(await Directory(directory).resolveSymbolicLinks()).toLowerCase()}',
    );
    AppLogger.instance.info(
      'Local web server ready',
      source: 'server',
      data: {
        'url': DesktopWebRuntime.contentUri.toString(),
        'directory': server.directory,
      },
    );
  }

  Future<void> dispose() async {
    _closed = true;
    await server.stop();
  }
}
