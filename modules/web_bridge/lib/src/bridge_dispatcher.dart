import 'dart:async';
import 'dart:convert';
import 'bridge_fault.dart';

typedef BridgeHandler = FutureOr<Object?> Function(Object? params);

typedef BridgeObserver =
    void Function(String method, bool ok, Duration elapsed);

/// Dispatches JS key/data messages received by addJavaScriptHandler.
class BridgeDispatcher {
  BridgeDispatcher({this.onCompleted});
  final BridgeObserver? onCompleted;
  final Map<String, BridgeHandler> _handlers = {};

  void register(String method, BridgeHandler handler) {
    if (method.trim().isEmpty) throw ArgumentError.value(method, 'method');
    if (_handlers.containsKey(method)) {
      throw StateError('Duplicate bridge method: $method');
    }
    _handlers[method] = handler;
  }

  bool unregister(String method) => _handlers.remove(method) != null;

  Future<Map<String, Object?>> dispatch(Object? input) async {
    final watch = Stopwatch()..start();
    final response = await _dispatch(input);
    try {
      onCompleted?.call(
        input is Map ? '${input['key']}' : '<invalid>',
        response['ok'] == true,
        watch.elapsed,
      );
    } catch (_) {
      /* Observability must not affect handler results. */
    }
    return response;
  }

  Future<Map<String, Object?>> _dispatch(Object? input) async {
    try {
      if (input is! Map) throw const FormatException('Expected an object');
      if (input['key'] is! String || (input['key'] as String).trim().isEmpty) {
        throw const FormatException('Expected key/data message');
      }
      final handler = _handlers[input['key']];
      if (handler == null) return _error('METHOD_NOT_FOUND', 'Unknown method');
      final params = input['data'];
      try {
        jsonEncode(params);
      } catch (_) {
        throw const FormatException('Parameters must be JSON');
      }
      final result = await Future<Object?>.sync(
        () => handler(params),
      ).timeout(const Duration(seconds: 15));
      jsonEncode(result);
      return {'ok': true, 'result': result};
    } on BridgeFault catch (fault) {
      return _error(fault.code, fault.message);
    } on FormatException {
      return _error('INVALID_REQUEST', 'Malformed request');
    } on TimeoutException {
      return _error('TIMEOUT', 'Handler timed out');
    } catch (_) {
      return _error('INTERNAL_ERROR', 'Handler failed');
    }
  }

  Map<String, Object?> _error(String code, String message) => {
    'ok': false,
    'error': {'code': code, 'message': message},
  };
}
