import 'dart:convert';
import 'dart:io';

class PortStore {
  PortStore(this.directory);
  final Directory directory;
  File get _file => File('${directory.path}/web-server.json');
  Future<int> read({required int fallback}) async {
    if (!await _file.exists()) return fallback;
    try {
      final data = jsonDecode(await _file.readAsString());
      if (data is! Map || data['schemaVersion'] != 1)
        throw const FormatException('Unknown port schema');
      final port = data['lastSuccessfulPort'];
      if (port is! int || port < 1024 || port > 65535)
        throw const FormatException('Invalid port');
      return port;
    } on FormatException {
      await _file.rename(
        '${_file.path}.${DateTime.now().microsecondsSinceEpoch}.corrupt',
      );
      return fallback;
    }
  }

  Future<void> write(int port) async {
    if (port < 1024 || port > 65535) throw ArgumentError.value(port);
    await directory.create(recursive: true);
    final pending = File('${_file.path}.tmp');
    await pending.writeAsString(
      jsonEncode({
        'schemaVersion': 1,
        'host': 'localhost',
        'lastSuccessfulPort': port,
        'updatedAtUtc': DateTime.now().toUtc().toIso8601String(),
      }),
      flush: true,
    );
    await pending.rename(_file.path);
  }
}
