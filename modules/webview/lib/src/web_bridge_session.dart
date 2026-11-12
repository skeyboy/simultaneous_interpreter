import 'dart:convert';

typedef FlutterMessageSender =
    Future<dynamic> Function({required String key, dynamic data});
typedef JavaScriptFunctionCaller =
    Future<dynamic> Function(String name, List<Object?> arguments);

/// A sender bound to one loaded document. Navigation invalidates old senders.
class WebBridgeSession {
  WebBridgeSession(this._send, {JavaScriptFunctionCaller? callFunction})
    : _callFunction = callFunction;
  final FlutterMessageSender _send;
  final JavaScriptFunctionCaller? _callFunction;
  bool _active = true;
  Future<dynamic> sendToJs({
    required String key,
    dynamic data = const {},
  }) async {
    if (!_active) throw StateError('Web document is no longer ready');
    if (key.trim().isEmpty) throw ArgumentError.value(key, 'key');
    return _send(key: key, data: data);
  }

  /// Calls a global JS function (including dotted paths), awaiting its result.
  Future<dynamic> callJsFunction(
    String name, {
    List<Object?> arguments = const [],
  }) async {
    if (!_active) throw StateError('Web document is no longer ready');
    if (!RegExp(
      r'^[a-zA-Z_$][a-zA-Z0-9_$]*(\.[a-zA-Z_$][a-zA-Z0-9_$]*)*$',
    ).hasMatch(name)) {
      throw ArgumentError.value(name, 'name', 'Expected a JS function path');
    }
    jsonEncode(arguments);
    final caller = _callFunction;
    if (caller == null) throw UnsupportedError('JS function calls unavailable');
    return caller(name, List<Object?>.unmodifiable(arguments));
  }

  void invalidate() => _active = false;
}
