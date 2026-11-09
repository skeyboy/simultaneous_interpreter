import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_static/shelf_static.dart';

/// A per-engine static server, owned by the host; never binds external interfaces.
class LocalWebServer {
  HttpServer? _server;
  Future<Uri>? _starting;
  Future<void>? _stopping;
  Uri? get origin => _server == null
      ? null
      : Uri(scheme: 'http', host: '127.0.0.1', port: _server!.port);
  String? _directory;
  String? get directory => _directory;

  Future<Uri> start({required String directory, int port = 0}) async {
    if (_server != null || _starting != null || _stopping != null)
      throw StateError('Server already running or stopping');
    final operation = _bind(directory, port);
    _starting = operation;
    try {
      return await operation;
    } finally {
      _starting = null;
    }
  }

  Future<Uri> _bind(String directory, int port) async {
    final folder = Directory(directory);
    if (!await folder.exists())
      throw ArgumentError('HTML directory does not exist');
    final canonical = await folder.resolveSymbolicLinks();
    if (!await File('$canonical/index.html').exists()) {
      throw ArgumentError('HTML directory must contain index.html');
    }
    final handler = createStaticHandler(
      canonical,
      defaultDocument: 'index.html',
      serveFilesOutsidePath: false,
    );
    final pipeline = const Pipeline()
        .addMiddleware(
          (inner) => (request) async {
            final response = await inner(request);
            return response.change(
              headers: {
                'Cache-Control': 'no-store',
                'X-Content-Type-Options': 'nosniff',
              },
            );
          },
        )
        .addHandler(handler);
    _server = await shelf_io.serve(
      pipeline,
      InternetAddress.loopbackIPv4,
      port,
    );
    _directory = canonical;
    return origin!;
  }

  Future<void> stop() => _stopping ??= _stop();

  Future<void> _stop() async {
    try {
      try {
        await _starting;
      } catch (_) {
        /* Nothing bound after startup failure. */
      }
      final server = _server;
      _server = null;
      _directory = null;
      await server?.close(force: true);
    } finally {
      _stopping = null;
    }
  }
}
