import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';

typedef BridgeEmitter = Future<void> Function(String name, Object? payload);
typedef BridgeRequestSender =
    Future<void> Function(String endpoint, Map<String, Object?> message);
typedef BridgeEventSender =
    Future<void> Function(String endpoint, String event, Object? payload);

class WebBridgeEndpointSession {
  const WebBridgeEndpointSession({required this.client, required this.emit});
  final BridgeClient client;
  final BridgeEmitter emit;
}

/// Immutable view of a document's endpoints. Removed endpoints reject further use.
class WebBridgeSession {
  WebBridgeSession(Map<String, WebBridgeEndpointSession> endpoints)
    : endpoints = Map.unmodifiable(endpoints);
  final Map<String, WebBridgeEndpointSession> endpoints;
  WebBridgeEndpointSession endpoint(String name) =>
      endpoints[name] ?? (throw StateError('Endpoint not ready: $name'));
  BridgeClient get client => endpoint(BridgeRegistry.defaultHandlerName).client;
  BridgeEmitter get emit => endpoint(BridgeRegistry.defaultHandlerName).emit;
}

/// Document lifecycle independent of widgets and WebView platform controllers.
class WebBridgeSessions {
  WebBridgeSessions({required this.sendRequest, required this.sendEvent});
  final BridgeRequestSender sendRequest;
  final BridgeEventSender sendEvent;
  final _endpoints = <String, WebBridgeEndpointSession>{};
  bool _ready = false;
  bool _disposed = false;
  bool get ready => _ready;
  WebBridgeSession? get snapshot =>
      _ready && _endpoints.isNotEmpty ? WebBridgeSession(_endpoints) : null;

  void open(Iterable<String> names) {
    if (_disposed) throw StateError('Sessions disposed');
    invalidate();
    _ready = true;
    for (final name in names) {
      add(name);
    }
  }

  void add(String name) {
    if (!_ready || _disposed || _endpoints.containsKey(name)) return;
    late final WebBridgeEndpointSession endpoint;
    void check() {
      if (!_ready || _disposed || !identical(_endpoints[name], endpoint)) {
        throw StateError('Endpoint session closed: $name');
      }
    }

    endpoint = WebBridgeEndpointSession(
      client: BridgeClient((message) async {
        check();
        await sendRequest(name, message);
      }),
      emit: (event, payload) async {
        check();
        await sendEvent(name, event, payload);
      },
    );
    _endpoints[name] = endpoint;
  }

  void receive(String name, Map response) =>
      _endpoints[name]?.client.receive(response);
  void remove(String name) => _endpoints.remove(name)?.client.dispose();
  void invalidate() {
    _ready = false;
    for (final endpoint in _endpoints.values) {
      endpoint.client.dispose();
    }
    _endpoints.clear();
  }

  void dispose() {
    invalidate();
    _disposed = true;
  }
}
