import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:interpreter_logging/logging.dart';
import 'package:interpreter_web_server/interpreter_web_server.dart';

/// The main engine owns all services; child engines borrow their actual URIs.
class WebRuntimeHost {
  static const channel = MethodChannel('interpreter/web_runtime');
  static const mode = kDebugMode
      ? 'debug'
      : kProfileMode
      ? 'profile'
      : 'release';
  final _services = <String, Future<Uri>>{};
  final _servers = <LocalWebServer>[];
  bool _closed = false;

  void install() {
    channel.setMethodCallHandler((call) async {
      if (call.method != 'acquire') throw MissingPluginException();
      if (_closed) throw StateError('Web runtime closed');
      final args = Map<String, Object?>.from(call.arguments as Map);
      final directory = await Directory(args['directory'] as String)
          .resolveSymbolicLinks();
      final business = args['business'] == true;
      final profile = args['profile'] as String;
      if (!RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(profile)) {
        throw ArgumentError('Invalid resource identity');
      }
      final key = '$profile|${directory.toLowerCase()}';
      final pending = _services.putIfAbsent(
        key,
        () => _start(directory, profile, business),
      );
      try {
        return (await pending).toString();
      } catch (_) {
        if (identical(_services[key], pending)) _services.remove(key);
        rethrow;
      }
    });
  }

  Future<Uri> _start(String directory, String profile, bool business) async {
    final support = Platform.environment['LOCALAPPDATA'];
    if (support == null) throw StateError('LOCALAPPDATA is unavailable');
    final root = Directory(
      '$support/SimultaneousInterpreter/runtime/$mode/$profile',
    );
    final server = LocalWebServer();
    _servers.add(server);
    try {
      WebStateStore? state;
      if (business) {
        final file = File('${root.path}/web-state.dpapi');
        final initial = <String, String>{};
        if (await file.exists()) {
          final plain = await channel.invokeMethod<Uint8List>(
            'unprotect',
            await file.readAsBytes(),
          );
          if (plain == null) throw StateError('Cannot decrypt Web state');
          final value = jsonDecode(utf8.decode(plain));
          initial.addAll(Map<String, String>.from(value as Map));
        }
        state = WebStateStore(initial, (json) async {
          final encrypted = await channel.invokeMethod<Uint8List>(
            'protect',
            Uint8List.fromList(utf8.encode(json)),
          );
          if (encrypted == null) throw StateError('Cannot encrypt Web state');
          await root.create(recursive: true);
          final pending = File('${file.path}.tmp');
          await pending.writeAsBytes(encrypted, flush: true);
          await pending.rename(file.path);
        });
      }
      final store = PortStore(root);
      final port = await store.read(fallback: kDebugMode ? 18081 : 8081);
      final uri = await server.start(
        directory: directory,
        port: port,
        retryOnConflict: true,
        localhost: true,
        historyFallback: business,
        state: state,
      );
      if (_closed) {
        await server.stop();
        throw StateError('Web runtime closed');
      }
      try {
        await store.write(uri.port);
      } catch (error) {
        AppLogger.instance.warning(
          'Could not remember local HTTP port',
          source: 'server',
          data: '$error',
        );
      }
      return uri;
    } catch (_) {
      await server.stop();
      _servers.remove(server);
      rethrow;
    }
  }

  Future<void> close() async {
    _closed = true;
    await Future.wait(_servers.map((server) => server.stop()));
    channel.setMethodCallHandler(null);
  }
}
