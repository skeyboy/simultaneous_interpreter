import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_static/shelf_static.dart';
import 'web_state_store.dart';

/// Owns its sockets; a successful port probe is never released and rebound.
class LocalWebServer {
  final _servers = <HttpServer>[];
  Future<Uri>? _starting;
  Future<void>? _stopping;
  bool _cancel = false;
  Uri? _origin;
  Uri? get origin => _origin;
  String? _directory;
  String? get directory => _directory;

  Future<Uri> start({
    required String directory,
    int port = 0,
    bool retryOnConflict = false,
    bool localhost = false,
    bool historyFallback = false,
    WebStateStore? state,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    if (_servers.isNotEmpty || _starting != null || _stopping != null) {
      throw StateError('Server already running or stopping');
    }
    if (port < 0 || port > 65535 || (retryOnConflict && port < 1024))
      throw ArgumentError.value(port, 'port');
    _cancel = false;
    final operation = _bind(
      directory,
      port,
      retryOnConflict,
      localhost,
      historyFallback,
      state,
      timeout,
    );
    _starting = operation;
    try {
      return await operation;
    } finally {
      _starting = null;
    }
  }

  Future<Uri> _bind(
    String directory,
    int port,
    bool retry,
    bool localhost,
    bool history,
    WebStateStore? state,
    Duration timeout,
  ) async {
    final folder = Directory(directory);
    if (!await folder.exists())
      throw ArgumentError('HTML directory does not exist');
    final canonical = await folder.resolveSymbolicLinks();
    final index = File('$canonical/index.html');
    if (!await index.exists())
      throw ArgumentError('HTML directory must contain index.html');
    final random = Random.secure();
    final token = base64UrlEncode(
      List.generate(32, (_) => random.nextInt(256)),
    );
    final readyToken = base64UrlEncode(
      List.generate(32, (_) => random.nextInt(256)),
    );
    final cookieName = '__si_${token.substring(0, 12)}';
    final staticHandler = createStaticHandler(
      canonical,
      defaultDocument: 'index.html',
      serveFilesOutsidePath: false,
    );
    Future<Response> handle(Request request) async {
      final path = request.url.path;
      if (path == '__interpreter/ready')
        return Response.ok(readyToken, headers: {'content-type': 'text/plain'});
      if (path == '__interpreter/state' && state != null) {
        if (request.method != 'POST' ||
            request.headers['x-interpreter-token'] != token ||
            request.headers['origin'] != origin?.origin)
          return Response.forbidden('Forbidden');
        try {
          final bytes = <int>[];
          await for (final chunk in request.read()) {
            bytes.addAll(chunk);
            if (bytes.length > WebStateStore.maximumBytes) return Response(413);
          }
          await state.apply(jsonDecode(utf8.decode(bytes)));
          return Response.ok(
            '{}',
            headers: {'content-type': 'application/json'},
          );
        } on FormatException {
          return Response(400);
        }
      }
      if (path.startsWith('__interpreter/'))
        return Response.notFound('Not found');
      final response = await staticHandler(request);
      final segments = request.url.pathSegments;
      final safeRoute =
          (segments.isEmpty || historyRoutes.contains(segments.first)) &&
          !segments.any(
            (part) => part == '..' || part.contains('.') || part.contains('\\'),
          ) &&
          !const [
            'api',
            'assets',
            'static',
            '__interpreter',
          ].contains(segments.firstOrNull);
      final fallback =
          history &&
          response.statusCode == 404 &&
          safeRoute &&
          const ['GET', 'HEAD'].contains(request.method) &&
          (request.headers['accept'] ?? '').contains('text/html');
      final isIndex =
          response.statusCode == 200 &&
          (path.isEmpty || path == 'index.html') &&
          const ['GET', 'HEAD'].contains(request.method);
      if (fallback || (isIndex && state != null)) {
        await response.read().drain<void>();
        if (state != null &&
            request.url.queryParameters['__interpreter_session'] != token &&
            !(request.headers['cookie'] ?? '')
                .split(';')
                .any((cookie) => cookie.trim() == '$cookieName=$token')) {
          return Response.forbidden('A host Web session is required');
        }
        final html = await index.readAsString();
        final script = state?.bootstrapScript(token) ?? '';
        final marker = RegExp(
          r'<head\b[^>]*>',
          caseSensitive: false,
        ).firstMatch(html);
        final content = marker == null
            ? '$script$html'
            : '${html.substring(0, marker.end)}$script${html.substring(marker.end)}';
        return Response.ok(
          request.method == 'HEAD' ? null : content,
          headers: {
            'content-type': 'text/html; charset=utf-8',
            if (state != null)
              'set-cookie':
                  '$cookieName=$token; HttpOnly; SameSite=Strict; Path=/',
          },
        );
      }
      return response;
    }

    final handler = const Pipeline()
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
        .addHandler(handle);
    final deadline = DateTime.now().add(timeout);
    var candidate = port;
    try {
      for (var attempt = 0; attempt < (retry ? 64512 : 1); attempt++) {
        if (retry && (_cancel || DateTime.now().isAfter(deadline)))
          throw StateError('Local server startup cancelled or timed out');
        if (!retry || !restrictedPorts.contains(candidate)) {
          try {
            final ipv4 = await shelf_io.serve(
              handler,
              InternetAddress.loopbackIPv4,
              candidate,
            );
            _servers.add(ipv4);
            if (localhost) {
              try {
                final ipv6 = await HttpServer.bind(
                  InternetAddress.loopbackIPv6,
                  ipv4.port,
                  v6Only: true,
                );
                _servers.add(ipv6);
                shelf_io.serveRequests(ipv6, handler);
              } on SocketException catch (error) {
                if (!const [
                  10047,
                  97,
                  47,
                  10049,
                  99,
                  49,
                ].contains(error.osError?.errorCode))
                  rethrow;
              }
            }
            _origin = Uri(
              scheme: 'http',
              host: localhost ? 'localhost' : '127.0.0.1',
              port: ipv4.port,
            );
            _directory = canonical;
            if (localhost) await _verifyReady(readyToken, deadline);
            if (retry && _cancel)
              throw StateError('Local server startup cancelled');
            return state == null
                ? origin!
                : origin!.replace(
                    queryParameters: {'__interpreter_session': token},
                  );
          } on SocketException catch (error) {
            await _closeSockets();
            // Dart also rejects a duplicate unshared bind before reaching the
            // OS; that documented runtime error has no native errno.
            final occupied = await _isOccupied(error, candidate);
            if (!retry || !occupied) rethrow;
          }
        }
        candidate = candidate == 65535 ? 1024 : candidate + 1;
      }
      throw StateError('No available local HTTP port');
    } catch (_) {
      await _closeSockets();
      rethrow;
    }
  }

  Future<void> _verifyReady(String token, DateTime deadline) async {
    final client = HttpClient()..findProxy = (_) => 'DIRECT';
    try {
      for (final host in [
        '127.0.0.1',
        if (_servers.length > 1) '::1',
        'localhost',
      ]) {
        final remaining = deadline.difference(DateTime.now());
        if (remaining <= Duration.zero)
          throw TimeoutException('Local server readiness timed out');
        final uri = origin!.replace(host: host, path: '/__interpreter/ready');
        final response = await (await client.getUrl(uri).timeout(remaining))
            .close()
            .timeout(remaining);
        if (response.statusCode != 200 ||
            await utf8.decoder.bind(response).join().timeout(remaining) !=
                token) {
          throw StateError('Local server readiness identity mismatch');
        }
      }
    } finally {
      client.close(force: true);
    }
  }

  Future<bool> _isOccupied(SocketException error, int port) async {
    if (const [10048, 98, 48].contains(error.osError?.errorCode) ||
        (error.osError?.message.startsWith('The shared flag to bind()') ??
            false))
      return true;
    // An exclusive Windows listener can report WSAEACCES instead of EADDRINUSE.
    // Only retry it when a live listener is confirmed; reserved/forbidden ports
    // without a listener remain real startup errors.
    if (Platform.isWindows && error.osError?.errorCode == 10013) {
      try {
        final connection = await Socket.connect(
          error.address ?? InternetAddress.loopbackIPv4,
          port,
          timeout: const Duration(milliseconds: 200),
        );
        connection.destroy();
        return true;
      } on SocketException {
        return false;
      }
    }
    return false;
  }

  Future<void> _closeSockets() async {
    final sockets = List<HttpServer>.of(_servers);
    _servers.clear();
    _origin = null;
    _directory = null;
    await Future.wait(sockets.map((server) => server.close(force: true)));
  }

  Future<void> stop() {
    _cancel = true;
    return _stopping ??= _stop();
  }

  Future<void> _stop() async {
    try {
      try {
        await _starting;
      } catch (_) {
        /* Nothing bound. */
      }
      await _closeSockets();
    } finally {
      _stopping = null;
    }
  }

  static const restrictedPorts = <int>{
    2049,
    3659,
    4045,
    5060,
    5061,
    6000,
    6566,
    6665,
    6666,
    6667,
    6668,
    6669,
    6697,
    10080,
  };
  static const historyRoutes = <String>{
    'home',
    'poster',
    'agenda',
    'login',
    'register',
    'forgotPassword',
    'resetPassword',
    'termsofuse',
    'privacypolicy',
    'meetlist',
    'meetdetails',
    'Inviteadmin',
    'addmeet',
    'ontrial',
    'conference',
    'translate',
    'translatenext',
    'summarizeContent',
    'landingpage',
    'temporaryUserSetting',
    'srtDownload',
    'preview',
    'interpreter',
    'loading',
    'aboutPnuts',
    'redeem',
    'textTranslate',
    'testWangYiDemo',
  };
}
