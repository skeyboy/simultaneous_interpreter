import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:test/test.dart';

void main() {
  test(
    'key/data handlers return nested values and structured errors',
    () async {
      final bridge = BridgeDispatcher()
        ..register('echo', (data) => data)
        ..register('fail', (_) => throw StateError('private'));
      final data = [
        null,
        {'text': "中文 ' \\ \n", 'active': true},
      ];
      expect(
        (await bridge.dispatch({'key': 'echo', 'data': data}))['result'],
        data,
      );
      expect(
        (await bridge.dispatch({'key': 'echo', 'data': null}))['result'],
        null,
      );
      expect((await bridge.dispatch({'key': 'fail'}))['error'], {
        'code': 'INTERNAL_ERROR',
        'message': 'Handler failed',
      });
      expect(
        ((await bridge.dispatch({'key': 'missing'}))['error'] as Map)['code'],
        'METHOD_NOT_FOUND',
      );
      for (final input in [
        null,
        [],
        {},
        {'method': 'echo'},
        {'key': ''},
      ]) {
        expect(
          ((await bridge.dispatch(input))['error'] as Map)['code'],
          'INVALID_REQUEST',
        );
      }
    },
  );
}
