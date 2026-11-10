import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_webview/interpreter_webview.dart';

void main() {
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
