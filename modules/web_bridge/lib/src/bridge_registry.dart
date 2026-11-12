import 'dart:async';
import 'dart:convert';
import 'bridge_dispatcher.dart';

/// Positional arguments from window.flutter_inappwebview.callHandler(name, ...args).
typedef RawBridgeHandler = FutureOr<Object?> Function(List<Object?> arguments);

class BridgeRegistration {
  const BridgeRegistration(this.name, this.added);
  final String name;
  final bool added;
}

/// Named transport endpoints. Routing always uses the native handler name,
/// never a caller-controlled payload field. One registry per WebView.
class BridgeRegistry {
  static const defaultHandlerName = 'interpreterBridge';
  final Map<String, BridgeDispatcher> _endpoints = {};
  final Map<String, RawBridgeHandler> _rawCallbacks = {};
  final _changes = StreamController<BridgeRegistration>.broadcast(sync: true);
  bool _disposed = false;
  final Set<void Function(String)> _validators = {};
  void addNameValidator(void Function(String) validator) {
    for (final name in names) {
      validator(name);
    }
    _validators.add(validator);
  }

  void removeNameValidator(void Function(String) validator) =>
      _validators.remove(validator);
  Stream<BridgeRegistration> get changes => _changes.stream;
  List<String> get names =>
      List.unmodifiable([..._endpoints.keys, ..._rawCallbacks.keys]);
  bool contains(String name) =>
      _endpoints.containsKey(name) || _rawCallbacks.containsKey(name);

  /// Returns only key/data dispatchers; use [contains] for either handler kind.
  BridgeDispatcher? operator [](String name) => _endpoints[name];
  void _validateRegistration(String name, {bool raw = false}) {
    if (_disposed) throw StateError('Registry disposed');
    final pattern = raw
        ? r'^[a-zA-Z][a-zA-Z0-9_./-]{0,63}$'
        : r'^[a-zA-Z][a-zA-Z0-9_.-]{0,63}$';
    if (!RegExp(pattern).hasMatch(name)) {
      throw ArgumentError.value(
        name,
        'handlerName',
        'Expected 1-64 ASCII identifier characters',
      );
    }
    for (final validator in _validators) {
      validator(name);
    }
    if (contains(name)) throw StateError('Duplicate JavaScript handler: $name');
  }

  void register(String name, BridgeDispatcher dispatcher) {
    _validateRegistration(name);
    _endpoints[name] = dispatcher;
    _changes.add(BridgeRegistration(name, true));
  }

  void registerCallback(String name, BridgeHandler callback) =>
      register(name, BridgeDispatcher()..register('invoke', callback));

  /// Registers a direct plugin callback, with raw JSON arguments and return value.
  /// Exceptions reject the JS promise; no key/data or ok/result envelope is added.
  void registerRawCallback(String name, RawBridgeHandler callback) {
    _validateRegistration(name, raw: true);
    _rawCallbacks[name] = callback;
    _changes.add(BridgeRegistration(name, true));
  }

  /// Transport entry point preserving zero, one, or multiple JS arguments.
  Future<Object?> dispatchJavaScriptHandler(
    String name,
    List<Object?> arguments,
  ) async {
    if (_disposed) throw StateError('Registry disposed');
    final callback = _rawCallbacks[name];
    if (callback == null) {
      return dispatch(name, arguments.length == 1 ? arguments.single : null);
    }
    jsonEncode(arguments);
    final result = await Future<Object?>.sync(
      () => callback(List<Object?>.unmodifiable(arguments)),
    ).timeout(const Duration(seconds: 15));
    jsonEncode(result);
    return result;
  }

  bool unregister(String name) {
    if (_disposed) throw StateError('Registry disposed');
    final dispatcher = _endpoints.remove(name);
    final callback = _rawCallbacks.remove(name);
    if (dispatcher == null && callback == null) return false;
    _changes.add(BridgeRegistration(name, false));
    return true;
  }

  Future<Map<String, Object?>> dispatch(String name, Object? input) async {
    Map<String, Object?> error(String code) => {
      'ok': false,
      'error': {'code': code, 'message': 'JavaScript handler unavailable'},
    };
    if (_disposed) return error('BRIDGE_CLOSED');
    final dispatcher = _endpoints[name];
    if (dispatcher == null) return error('HANDLER_NOT_FOUND');
    return dispatcher.dispatch(input);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    final previous = names;
    _endpoints.clear();
    _rawCallbacks.clear();
    for (final name in previous) {
      _changes.add(BridgeRegistration(name, false));
    }
    _changes.close();
  }
}
