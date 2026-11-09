import 'dart:convert';

abstract interface class LogTransport {
  Future<void> append(Map<String, Object?> entry);
  Future<List<Map<String, Object?>>> read({int afterSequence = 0});
}

/// Structured logging independent of Flutter/platform channels.
class AppLogger {
  AppLogger([this.transport]);
  static AppLogger instance = AppLogger();
  final LogTransport? transport;
  Future<void> _pending = Future.value();
  int failedWrites = 0;
  int droppedWrites = 0;
  int _queued = 0;
  static const levels = ['debug', 'info', 'warning', 'error'];
  void write(
    String level,
    String message, {
    String source = 'app',
    Object? data,
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (!levels.contains(level)) throw ArgumentError.value(level, 'level');
    if (_queued >= 1000) {
      droppedWrites++;
      return;
    }
    String limit(String value, int max) =>
        value.length > max ? value.substring(0, max) : value;
    String? details;
    if (data != null) {
      try {
        details = jsonEncode(data);
      } catch (_) {
        details = data.toString();
      }
    }
    final entry = <String, Object?>{
      'time': DateTime.now().toUtc().toIso8601String(),
      'level': level,
      'message': limit(message, 4000),
      'source': limit(source, 80),
      if (details != null) 'data': limit(details, 8000),
      if (error != null) 'error': limit(error.toString(), 4000),
      if (stackTrace != null) 'stackTrace': limit(stackTrace.toString(), 8000),
    };
    _queued++;
    _pending = _pending.then((_) async {
      try {
        await transport?.append(entry);
      } catch (_) {
        failedWrites++;
      } finally {
        _queued--;
      }
    });
  }

  void debug(String message, {String source = 'app', Object? data}) =>
      write('debug', message, source: source, data: data);
  void info(String message, {String source = 'app', Object? data}) =>
      write('info', message, source: source, data: data);
  void warning(String message, {String source = 'app', Object? data}) =>
      write('warning', message, source: source, data: data);
  void error(
    String message, {
    String source = 'app',
    Object? error,
    StackTrace? stackTrace,
  }) => write(
    'error',
    message,
    source: source,
    error: error,
    stackTrace: stackTrace,
  );
  Future<void> flush() => _pending;
  Future<List<Map<String, Object?>>> read({int afterSequence = 0}) async =>
      await transport?.read(afterSequence: afterSequence) ?? [];
}
