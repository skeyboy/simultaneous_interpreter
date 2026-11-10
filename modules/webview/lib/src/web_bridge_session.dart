typedef FlutterMessageSender =
    Future<dynamic> Function({required String key, dynamic data});

/// A sender bound to one loaded document. Navigation invalidates old senders.
class WebBridgeSession {
  WebBridgeSession(this._send);
  final FlutterMessageSender _send;
  bool _active = true;
  Future<dynamic> sendToJs({
    required String key,
    dynamic data = const {},
  }) async {
    if (!_active) throw StateError('Web document is no longer ready');
    if (key.trim().isEmpty) throw ArgumentError.value(key, 'key');
    return _send(key: key, data: data);
  }

  void invalidate() => _active = false;
}
