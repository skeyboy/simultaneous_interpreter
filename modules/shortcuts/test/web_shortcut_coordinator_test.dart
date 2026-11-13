import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_shortcuts/interpreter_shortcuts.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_webview/interpreter_webview.dart';

class Backend implements WebShortcutBackend {
  int generation = 0, calls = 0;
  List<WebShortcutBinding> bindings = [];
  bool fail = false;
  Completer<void>? gate;
  @override
  Future<Map<String, Object?>> replace(
    int value,
    List<WebShortcutBinding> items,
  ) async {
    calls++;
    await gate?.future;
    generation = value;
    bindings = fail ? [] : items;
    return fail ? const WebShortcutFault('occupied').result : {'success': true};
  }
}

Map<String, Object?> config({
  String action = 'any.web.action',
  String key = 'M',
  bool enabled = true,
}) => {
  'enabled': enabled,
  'bindings': [
    {
      'action': action,
      'modifiers': ['Alt'],
      'keys': [key],
    },
  ],
};

void main() {
  late Backend backend;
  late WebShortcutCoordinator service;
  late List<Map<String, Object?>> events;
  WebBridgeSession session() =>
      WebBridgeSession(({required key, dynamic data}) async {
        events.add({'key': key, 'data': data});
      });
  setUp(() {
    backend = Backend();
    events = [];
    service = WebShortcutCoordinator(backend)..setSession(session());
  });
  tearDown(() async {
    backend.gate?.complete();
    backend.gate = null;
    await service.close();
  });

  test('raw Web contract initializes, echoes arbitrary action, updates, deduplicates and pauses', () async {
    final registry = BridgeRegistry();
    addTearDown(registry.dispose);
    registerWebShortcutHandler(registry, service.apply);
    expect(
      await registry.dispatchJavaScriptHandler('interpreterSetShortcuts', [
        config(),
      ]),
      {'success': true},
    );
    expect(backend.bindings.single.codes, [0x12, 0x4d]);
    await service.fired({
      'generation': backend.generation,
      'action': 'any.web.action',
    });
    expect(events.single, {
      'key': 'interpreterShortcut',
      'data': {'action': 'any.web.action'},
    });
    final old = backend.generation;
    await service.apply(config(key: 'F8', action: 'another.action'));
    expect(backend.bindings.single.action, 'another.action');
    final calls = backend.calls;
    await service.apply(config(key: 'F8', action: 'another.action'));
    expect(backend.calls, calls);
    await service.fired({'generation': old, 'action': 'any.web.action'});
    await service.fired({
      'generation': backend.generation,
      'action': 'not.bound',
    });
    expect(events, hasLength(1));
    await service.apply(config(enabled: false));
    expect(backend.bindings, isEmpty);
    await service.fired({
      'generation': backend.generation,
      'action': 'any.web.action',
    });
    expect(events, hasLength(1));
    await service.apply(config());
    expect(backend.bindings, hasLength(1));
    await service.apply({'enabled': true, 'bindings': []});
    expect(backend.bindings, isEmpty);
  });

  test('invalid request and backend failures clear all old bindings; retry succeeds', () async {
    await service.apply(config());
    expect((await service.apply(null))['success'], false);
    expect(backend.bindings, isEmpty);
    await service.apply(config());
    backend.fail = true;
    expect((await service.apply(config(key: 'F9')))['success'], false);
    expect(backend.bindings, isEmpty);
    backend.fail = false;
    expect((await service.apply(config(key: 'F9')))['success'], true);
  });

  test('navigation revokes immediately and in-flight configuration cannot reactivate the old document', () async {
    await service.apply(config());
    final old = backend.generation;
    backend.gate = Completer<void>();
    final pending = service.apply(config(key: 'F8'));
    await Future<void>.delayed(Duration.zero);
    service.setSession(null);
    await service.fired({'generation': old, 'action': 'any.web.action'});
    expect(events, isEmpty);
    backend.gate!.complete();
    backend.gate = null;
    expect((await pending)['success'], false);
    service.setSession(session());
    await service.apply(config(action: 'fresh.action'));
    expect(backend.bindings.single.action, 'fresh.action');
    await service.fired({'generation': old, 'action': 'any.web.action'});
    expect(events, isEmpty);
    await service.fired({
      'generation': backend.generation,
      'action': 'fresh.action',
    });
    expect(events.single['data'], {'action': 'fresh.action'});
  });

  test(
    'quick consecutive changes apply only the latest configuration',
    () async {
      final first = service.apply(config(key: 'F8'));
      final second = service.apply(config(key: 'F9'));
      await Future.wait([first, second]);
      expect(backend.bindings.single.codes, [0x12, 0x78]);
    },
  );

  test(
    'Web arrays cover ordinary chords, modifier-only chords and native aliases',
    () {
      final parsed = WebShortcutConfiguration.parse({
        'enabled': true,
        'bindings': [
          {
            'action': 'pair',
            'modifiers': [],
            'keys': ['A', 'B'],
          },
          {
            'action': 'mods',
            'modifiers': ['Ctrl', 'Shift'],
            'keys': [],
          },
          {
            'action': 'meta',
            'modifiers': ['Meta'],
            'keys': ['Space'],
          },
        ],
      });
      expect(parsed.bindings.map((item) => item.codes), [
        [65, 66],
        [16, 17],
        [32, 91],
      ]);
      for (final bindings in [
        [
          {
            'action': 'bad',
            'modifiers': [],
            'keys': ['Unknown'],
          },
        ],
        [
          {'action': 'bad', 'modifiers': [], 'keys': []},
        ],
        [
          {
            'action': 'bad',
            'modifiers': ['Control'],
            'keys': ['M'],
          },
        ],
        [
          {
            'action': 'bad',
            'modifiers': ['Ctrl', 'Alt'],
            'keys': ['M'],
          },
        ],
        [
          {
            'action': 'a',
            'modifiers': [],
            'keys': ['=', 'A'],
          },
          {
            'action': 'b',
            'modifiers': [],
            'keys': ['Plus', 'A'],
          },
        ],
      ]) {
        expect(
          () => WebShortcutConfiguration.parse({
            'enabled': true,
            'bindings': bindings,
          }),
          throwsA(isA<WebShortcutFault>()),
        );
      }
    },
  );
}
