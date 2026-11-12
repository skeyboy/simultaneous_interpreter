import 'bridge_dispatcher.dart';
import 'bridge_registry.dart';

typedef BridgeDispatcherFactory = BridgeDispatcher Function(String handlerName);

/// Implemented by generated module bindings; holds no global registry or state.
abstract class BridgeModuleBindings {
  const BridgeModuleBindings();

  List<String> get handlerNames;

  void registerMethods(String handlerName, BridgeDispatcher dispatcher);

  BridgeDispatcher createDispatcher(
    String handlerName, {
    BridgeDispatcherFactory? dispatcherFactory,
  }) {
    if (!handlerNames.contains(handlerName)) {
      throw ArgumentError.value(handlerName, 'handlerName', 'Unknown handler');
    }
    final dispatcher =
        dispatcherFactory?.call(handlerName) ?? BridgeDispatcher();
    registerMethods(handlerName, dispatcher);
    return dispatcher;
  }

  void registerInto(
    BridgeRegistry registry, {
    BridgeDispatcherFactory? dispatcherFactory,
  }) {
    // Fail before installing anything if this module overlaps an existing one.
    for (final name in handlerNames) {
      if (registry[name] != null) {
        throw StateError('Duplicate JavaScript handler: $name');
      }
    }
    final dispatchers = {
      for (final name in handlerNames)
        name: createDispatcher(name, dispatcherFactory: dispatcherFactory),
    };
    for (final entry in dispatchers.entries) {
      registry.register(entry.key, entry.value);
    }
  }
}
