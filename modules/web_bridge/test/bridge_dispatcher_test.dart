import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:test/test.dart';

void main() {
  test('public business faults retain their stable codes', () async {
    final bridge = BridgeDispatcher()
      ..register(
        'conflict',
        (_) => throw const BridgeFault(
          'REVISION_CONFLICT',
          'Reload configuration',
        ),
      );
    final response = await bridge.dispatch({
      'version': 1,
      'id': 'fault',
      'method': 'conflict',
    });
    expect(response['ok'], false);
    expect(response['error'], {
      'code': 'REVISION_CONFLICT',
      'message': 'Reload configuration',
    });
  });

  test('invalid JSON parameters never execute business handlers', () async {
    var calls = 0;
    final bridge = BridgeDispatcher()..register('run', (_) => ++calls);
    for (final params in [Object(), double.nan]) {
      final response = await bridge.dispatch({
        'version': 1,
        'id': 'invalid',
        'method': 'run',
        'params': params,
      });
      expect((response['error'] as Map)['code'], 'INVALID_REQUEST');
    }
    expect(calls, 0);
  });

  test('malformed replies do not consume pending requests', () async {
    late Map<String, Object?> request;
    final client = BridgeClient((message) async {
      request = message;
    });
    final result = client.call('echo');
    await Future<void>.delayed(Duration.zero);
    expect(
      () => client.receive({
        'version': 1,
        'type': 'response',
        'id': request['id'],
        'ok': false,
      }),
      throwsFormatException,
    );
    expect(
      () => client.receive({'version': 1, 'type': 'response', 'ok': true}),
      throwsFormatException,
    );
    client.receive({
      'version': 1,
      'type': 'response',
      'id': request['id'],
      'ok': true,
      'result': 'valid',
    });
    expect(await result, 'valid');
    client.dispose();
  });

  test(
    'logging observer failures never change successful RPC results',
    () async {
      final bridge = BridgeDispatcher(
        onCompleted: (_, _, _) => throw StateError('logging down'),
      )..register('echo', (params) => params);
      expect(
        (await bridge.dispatch({
          'version': 1,
          'id': 'log',
          'method': 'echo',
          'params': null,
        }))['ok'],
        true,
      );
    },
  );
  test('JSON values and absent payload round trip', () async {
    final bridge = BridgeDispatcher()..register('echo', (p) => p);
    for (final data in [
      null,
      [],
      {},
      '',
      false,
      0,
      {
        'nested': [
          null,
          {'text': '中文'},
        ],
      },
    ]) {
      final response = await bridge.dispatch({
        'version': 1,
        'id': 'a',
        'method': 'echo',
        'params': data,
      });
      expect(response['result'], data);
      expect(response['ok'], true);
    }
    expect(
      (await bridge.dispatch({
        'version': 1,
        'id': 'a',
        'method': 'echo',
      }))['result'],
      null,
    );
  });
  test('native response correlation, null result and disposal', () async {
    late BridgeClient client;
    client = BridgeClient((message) async {
      client.receive({
        'version': 1,
        'type': 'response',
        'id': message['id'],
        'ok': true,
        'result': message['params'],
      });
    });
    expect(await client.call('echo'), null);
    expect(
      await client.call('echo', {
        'items': [null, true],
      }),
      {
        'items': [null, true],
      },
    );
    client.dispose();
    await expectLater(client.call('echo'), throwsStateError);
  });
  test('native timeout and transport errors', () async {
    final client = BridgeClient(
      (_) async {},
      timeout: const Duration(milliseconds: 5),
    );
    await expectLater(client.call('silent'), throwsA(isA<Exception>()));
    client.dispose();
    final broken = BridgeClient((_) async => throw StateError('transport'));
    await expectLater(broken.call('echo'), throwsStateError);
    broken.dispose();
  });
  test('round trip preserves request id and async result', () async {
    final bridge = BridgeDispatcher()
      ..register('echo', (params) async => params);
    expect(
      await bridge.dispatch({
        'version': 1,
        'id': 'a',
        'method': 'echo',
        'params': {'text': '中文'},
      }),
      {
        'version': 1,
        'id': 'a',
        'type': 'response',
        'ok': true,
        'result': {'text': '中文'},
      },
    );
  });
  test('rejects malformed and unknown requests', () async {
    final bridge = BridgeDispatcher();
    for (final input in [
      null,
      [],
      {'id': 3},
      {'version': 2, 'id': 'a', 'method': 'x'},
    ]) {
      final result = await bridge.dispatch(input);
      expect((result['error'] as Map)['code'], 'INVALID_REQUEST');
    }
    final result = await bridge.dispatch({
      'version': 1,
      'id': 'a',
      'method': 'missing',
    });
    expect((result['error'] as Map)['code'], 'METHOD_NOT_FOUND');
  });
  test('conceals internal errors and forbids duplicate handlers', () async {
    final bridge = BridgeDispatcher()
      ..register('fail', (_) => throw StateError('secret'));
    expect(() => bridge.register('fail', (_) => null), throwsStateError);
    final result = await bridge.dispatch({
      'version': 1,
      'id': 'a',
      'method': 'fail',
    });
    expect((result['error'] as Map)['code'], 'INTERNAL_ERROR');
    expect(result.toString(), isNot(contains('secret')));
  });
}
