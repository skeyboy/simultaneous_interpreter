import 'package:interpreter_logging/logging.dart';
import 'dart:io';
import 'package:interpreter_web_server/interpreter_web_server.dart';
import 'package:interpreter_webview/interpreter_webview.dart';

/// Host-owned initialization; the dev gate runs before binding a local server.
class DesktopRuntime {
  final LocalWebServer server = LocalWebServer();
  bool _webviewReady = false;
  bool _closed = false;
  Future<void> start(String? folder) async {
    AppLogger.instance.info('Starting local web runtime', source: 'runtime');
    if (_closed) throw StateError('Runtime closed');
    if (!_webviewReady) {
      await DesktopWebRuntime.initialize();
      _webviewReady = true;
    }
    if (_closed) throw StateError('Runtime closed');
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
