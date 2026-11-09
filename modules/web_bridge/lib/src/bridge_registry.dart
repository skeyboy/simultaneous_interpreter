import 'dart:async';
import 'bridge_dispatcher.dart';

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
  List<String> get names => List.unmodifiable(_endpoints.keys);
  BridgeDispatcher? operator [](String name) => _endpoints[name];
  void register(String name, BridgeDispatcher dispatcher) {
    if (_disposed) throw StateError('Registry disposed');
    if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9_.-]{0,63}$').hasMatch(name)) {
      throw ArgumentError.value(
        name,
        'handlerName',
        'Expected 1-64 ASCII identifier characters',
      );
    }
    for (final validator in _validators) {
      validator(name);
    }
    if (_endpoints.containsKey(name))
      throw StateError('Duplicate JavaScript handler: $name');
    _endpoints[name] = dispatcher;
    _changes.add(BridgeRegistration(name, true));
  }

  void registerCallback(String name, BridgeHandler callback) =>
      register(name, BridgeDispatcher()..register('invoke', callback));
  bool unregister(String name) {
    if (_disposed) throw StateError('Registry disposed');
    if (_endpoints.remove(name) == null) return false;
    _changes.add(BridgeRegistration(name, false));
    return true;
  }

  Future<Map<String, Object?>> dispatch(String name, Object? input) async {
    Map<String, Object?> error(String code) => {
      'version': 1,
      'type': 'response',
      'handlerName': name,
      'id': input is Map && input['id'] is String ? input['id'] : null,
      'ok': false,
      'error': {
        'code': code,
        'message': 'Bridge endpoint unavailable or mismatched',
      },
    };
    if (_disposed) return error('BRIDGE_CLOSED');
    if (input is Map &&
        input['handlerName'] != null &&
        input['handlerName'] != name)
      return error('HANDLER_MISMATCH');
    final dispatcher = _endpoints[name];
    if (dispatcher == null) return error('HANDLER_NOT_FOUND');
    return {...await dispatcher.dispatch(input), 'handlerName': name};
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    final previous = names;
    _endpoints.clear();
    for (final name in previous) {
      _changes.add(BridgeRegistration(name, false));
    }
    _changes.close();
  }
}
