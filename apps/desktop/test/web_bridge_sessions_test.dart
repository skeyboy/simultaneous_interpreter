import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_webview/interpreter_webview.dart';

void main() {
  test('navigation closes pending calls and old event senders', () async {
    final events = <String>[];
    final sessions = WebBridgeSessions(
      sendRequest: (_, _) async {},
      sendEvent: (name, event, _) async {
        events.add('$name.$event');
      },
    );
    sessions.open(['alpha']);
    final old = sessions.snapshot!.endpoint('alpha');
    final pending = expectLater(old.client.call('waiting'), throwsStateError);
    sessions.invalidate();
    await pending;
    expect(sessions.snapshot, null);
    sessions.open(['alpha']);
    await expectLater(old.emit('stale', null), throwsStateError);
    await sessions.snapshot!.endpoint('alpha').emit('current', null);
    expect(events, ['alpha.current']);
    sessions.dispose();
    sessions.dispose();
    expect(() => sessions.open(['alpha']), throwsStateError);
  });

  test('removal isolates endpoints and snapshots are immutable', () async {
    late WebBridgeSessions sessions;
    sessions = WebBridgeSessions(
      sendRequest: (name, message) async {
        sessions.receive(name, {
          'version': 1,
          'type': 'response',
          'id': message['id'],
          'ok': true,
          'result': name,
        });
      },
      sendEvent: (_, _, _) async {},
    );
    sessions.open(['alpha', 'beta']);
    final snapshot = sessions.snapshot!;
    expect(() => snapshot.endpoints.clear(), throwsUnsupportedError);
    sessions.remove('alpha');
    await expectLater(
      snapshot.endpoint('alpha').client.call('echo'),
      throwsStateError,
    );
    expect(await snapshot.endpoint('beta').client.call('echo'), 'beta');
    sessions.add('gamma');
    expect(snapshot.endpoints.containsKey('gamma'), false);
    expect(sessions.snapshot!.endpoints.keys, ['beta', 'gamma']);
    sessions.dispose();
  });
}
