import 'dart:async';
import 'dart:convert';

/// One native request client per WebView document.
class BridgeClient {
  BridgeClient(this.send, {this.timeout = const Duration(seconds: 20)});
  final Future<void> Function(Map<String, Object?>) send;
  final Duration timeout;
  final Map<String, Completer<Object?>> _pending = {};
  int _sequence = 0;
  bool _closed = false;
  Future<Object?> call(String method, [Object? params]) async {
    if (_closed) throw StateError('Bridge closed');
    jsonEncode(params);
    if (method.trim().isEmpty) throw ArgumentError.value(method);
    final id = 'native-${identityHashCode(this)}-${++_sequence}';
    final pending = Completer<Object?>();
    _pending[id] = pending;
    try {
      final result = pending.future.timeout(timeout);
      Future.sync(
        () => send({
          'version': 1,
          'type': 'request',
          'id': id,
          'method': method,
          'params': params,
        }),
      ).catchError((Object e, StackTrace st) {
        if (!pending.isCompleted) pending.completeError(e, st);
      });
      return await result;
    } finally {
      _pending.remove(id);
    }
  }

  void receive(Map response) {
    if (response['version'] != 1 ||
        response['type'] != 'response' ||
        response['id'] is! String ||
        (response['id'] as String).isEmpty ||
        response['ok'] is! bool ||
        (response['ok'] == false &&
            (response['error'] is! Map ||
                (response['error'] as Map)['code'] is! String ||
                (response['error'] as Map)['message'] is! String)))
      throw const FormatException('Invalid response');
    final pending = _pending[response['id']];
    if (pending == null || pending.isCompleted) return;
    if (response['ok'] == true) {
      pending.complete(response['result']);
    } else {
      pending.completeError(StateError('JS error: ${response['error']}'));
    }
  }

  void dispose() {
    _closed = true;
    for (final pending in _pending.values) {
      if (!pending.isCompleted)
        pending.completeError(StateError('Bridge closed'));
    }
    _pending.clear();
  }
}
