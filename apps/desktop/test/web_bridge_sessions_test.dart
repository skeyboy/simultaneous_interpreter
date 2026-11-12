import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_webview/interpreter_webview.dart';

void main() {
  test(
    'function calls preserve positional JSON arguments and reject stale use',
    () async {
      String? called;
      List<Object?>? received;
      final session = WebBridgeSession(
        ({required key, dynamic data}) async => null,
        callFunction: (name, args) async {
          called = name;
          received = args;
          return {'ready': true};
        },
      );
      final arguments = <Object?>[
        [
          {'deviceId': 'demo', 'label': "中文 '\n"},
        ],
        null,
      ];
      expect(
        await session.callJsFunction(
          'window.example.update',
          arguments: arguments,
        ),
        {'ready': true},
      );
      expect(called, 'window.example.update');
      expect(received, arguments);
      for (final invalid in ['', 'f();alert(1)', 'window["f"]', 'a..b']) {
        await expectLater(session.callJsFunction(invalid), throwsArgumentError);
      }
      session.invalidate();
      await expectLater(session.callJsFunction('example'), throwsStateError);
    },
  );

  test('document sender preserves JSON values and rejects stale use', () async {
    final messages = <Map<String, dynamic>>[];
    final session = WebBridgeSession(({required key, dynamic data}) async {
      messages.add({'key': key, 'data': data});
      return true;
    });
    expect(
      await session.sendToJs(
        key: 'demo',
        data: [
          null,
          {'text': '中文'},
        ],
      ),
      true,
    );
    await session.sendToJs(key: 'default');
    await session.sendToJs(key: 'empty', data: null);
    expect(messages, [
      {
        'key': 'demo',
        'data': [
          null,
          {'text': '中文'},
        ],
      },
      {'key': 'default', 'data': {}},
      {'key': 'empty', 'data': null},
    ]);
    session.invalidate();
    await expectLater(session.sendToJs(key: 'stale'), throwsStateError);
    expect(messages.length, 3);
  });
}
