import 'dart:async';
import 'dart:convert';
import 'bridge_fault.dart';

typedef BridgeHandler = FutureOr<Object?> Function(Object? params);

typedef BridgeObserver =
    void Function(String method, bool ok, Duration elapsed);

/// Protocol-only method namespace, independent of the transport.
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
        input is Map ? '${input['method']}' : '<invalid>',
        response['ok'] == true,
        watch.elapsed,
      );
    } catch (_) {
      /* Observability must not affect RPC results. */
    }
    return response;
  }

  Future<Map<String, Object?>> _dispatch(Object? input) async {
    Object? id;
    try {
      if (input is! Map) throw const FormatException('Expected an object');
      id = input['id'];
      if (id is! String ||
          input['version'] != 1 ||
          input['method'] is! String ||
          (input['method'] as String).trim().isEmpty ||
          id.isEmpty ||
          (input['type'] != null && input['type'] != 'request')) {
        throw const FormatException('Invalid v1 request');
      }
      final handler = _handlers[input['method']];
      if (handler == null)
        return _error(id, 'METHOD_NOT_FOUND', 'Unknown method');
      final params = input['params'];
      try {
        jsonEncode(params);
      } catch (_) {
        throw const FormatException('Parameters must be JSON');
      }
      final result = await Future<Object?>.sync(
        () => handler(params),
      ).timeout(const Duration(seconds: 15));
      jsonEncode(result);
      return {
        'version': 1,
        'id': id,
        'type': 'response',
        'ok': true,
        'result': result,
      };
    } on BridgeFault catch (fault) {
      return _error(id, fault.code, fault.message);
    } on FormatException {
      return _error(id, 'INVALID_REQUEST', 'Malformed request');
    } on TimeoutException {
      return _error(id, 'TIMEOUT', 'Handler timed out');
    } catch (_) {
      return _error(id, 'INTERNAL_ERROR', 'Handler failed');
    }
  }

  Map<String, Object?> _error(Object? id, String code, String message) => {
    'version': 1,
    'id': id is String ? id : null,
    'type': 'response',
    'ok': false,
    'error': {'code': code, 'message': message},
  };
}
