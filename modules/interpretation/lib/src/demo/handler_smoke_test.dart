import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_webview/interpreter_webview.dart';

Future<Map<String, Object?>> verifyHandlerSessions(
  WebBridgeSession session,
  BridgeRegistry registry,
) async {
  final payload = {
    'items': [
      null,
      {'text': '多 handler 中文'},
    ],
  };
  for (final name in ['logBridge', 'windowBridge', 'echoBridge']) {
    final result = await session
        .endpoint(name)
        .client
        .call('web.echo', payload);
    if (result is! Map || result['handlerName'] != name)
      throw StateError('Response crossed endpoint: $name');
  }
  final js = await session.client.call('web.multiHandlerDemo');
  if (js is! Map || js['passed'] != true)
    throw StateError('JS multi-handler scenario failed');
  await session.client.call('web.resetEndpointEvents');
  await session.endpoint('logBridge').emit('demo.event', null);
  await session.endpoint('windowBridge').emit('demo.event', payload);
  final events = await session.client.call('web.endpointEvents');
  if (events is! Map ||
      events['interpreterBridge'] != 0 ||
      events['logBridge'] != 1 ||
      events['windowBridge'] != 1)
    throw StateError('Endpoint event leaked');
  // Exercise live addJavaScriptHandler/removeJavaScriptHandler without reloading.
  final name = 'smokeRuntime';
  registry.registerCallback(name, (params) => params);
  try {
    final result = await session.client.call('web.runtimeHandlerDemo', {
      'handlerName': name,
      'payload': payload,
    });
    if (result is! Map || result['items'] is! List)
      throw StateError('Dynamic endpoint failed');
  } finally {
    registry.unregister(name);
  }
  return {
    'passed': true,
    'handlers': session.endpoints.keys.toList(),
    'events': events,
  };
}
