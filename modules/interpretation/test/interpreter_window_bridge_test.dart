import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_core/interpreter_core.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_interpretation/src/application/interpreter_window_bridge.dart';

class _Windows implements DesktopWindows {
  bool pinned = false;
  WindowSizeOptions? size;
  bool fail = false;
  String mode = 'normal';
  @override
  Future<Map<String, Object?>> setAlwaysOnTop(bool enabled) async {
    pinned = enabled;
    return {'alwaysOnTop': pinned};
  }

  @override
  Future<Map<String, Object?>> setSize(WindowSizeOptions options) async {
    if (fail) throw StateError('resize failed');
    size = options;
    mode = options.mode ?? mode;
    return {...options.toJson(), 'mode': mode};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'reported 933x210 normal / 360x249 floating sequence reaches native',
    () async {
      final windows = _Windows();
      final registry = BridgeRegistry();
      final modes = <String>[];
      addTearDown(registry.dispose);
      registerInterpreterWindowHandlers(
        registry,
        windows,
        onModeChanged: modes.add,
      );
      for (final mode in [
        'normal',
        'floating',
        'normal',
        'floating',
        'normal',
      ]) {
        final payload = {
          'mode': mode,
          'width': mode == 'normal' ? 933 : 360,
          'height': mode == 'normal' ? 210 : 249,
        };
        await registry.dispatchJavaScriptHandler('interpreterSetWindowSize', [
          payload,
        ]);
        expect(windows.size!.toJson(), payload);
      }
      expect(modes, ['normal', 'floating', 'normal', 'floating', 'normal']);
      expect(windows.size!.height, 210);
    },
  );
  test(
    'partial updates preserve omissions and publish the actual mode',
    () async {
      final registry = BridgeRegistry();
      final windows = _Windows();
      final modes = <String>[];
      addTearDown(registry.dispose);
      registerInterpreterWindowHandlers(
        registry,
        windows,
        onModeChanged: modes.add,
      );
      for (final payload in <Map<String, Object?>>[
        {},
        {'mode': 'floating'},
        {'width': 420},
        {'height': 310},
        {'x': -120, 'y': 0},
        {'resizable': false},
        {'mode': 'normal'},
      ]) {
        await registry.dispatchJavaScriptHandler('interpreterSetWindowSize', [
          payload,
        ]);
        expect(windows.size!.toJson(), payload);
      }
      expect(modes, [
        'normal',
        'floating',
        'floating',
        'floating',
        'floating',
        'floating',
        'normal',
      ]);
    },
  );
  test(
    'page positional handlers pin/unpin and publish mode only after success',
    () async {
      final registry = BridgeRegistry();
      final windows = _Windows();
      final modes = <String>[];
      addTearDown(registry.dispose);
      registerInterpreterWindowHandlers(
        registry,
        windows,
        onModeChanged: modes.add,
      );
      for (final enabled in [true, false]) {
        expect(
          await registry.dispatchJavaScriptHandler('interpreterSetPinned', [
            enabled,
          ]),
          {'alwaysOnTop': enabled},
        );
        expect(windows.pinned, enabled);
      }
      for (final mode in ['floating', 'floating', 'normal']) {
        final size = {'width': 360.0, 'height': 360, 'mode': mode};
        await registry.dispatchJavaScriptHandler('interpreterSetWindowSize', [
          size,
        ]);
        expect(windows.size!.toJson(), {
          'width': 360,
          'height': 360,
          'mode': mode,
        });
      }
      expect(modes, ['floating', 'floating', 'normal']);
      await registry.dispatchJavaScriptHandler('interpreterSetWindowSize', [
        {'width': 360, 'height': 360, 'mode': 'floating', 'resizable': false},
      ]);
      expect(windows.size!.resizable, false);
      expect(modes, ['floating', 'floating', 'normal', 'floating']);
      windows.fail = true;
      await expectLater(
        registry.dispatchJavaScriptHandler('interpreterSetWindowSize', [
          {'width': 360, 'height': 360, 'mode': 'floating'},
        ]),
        throwsStateError,
      );
      expect(modes, ['floating', 'floating', 'normal', 'floating']);
    },
  );

  test('invalid inputs never reach native window operations', () async {
    final registry = BridgeRegistry();
    final windows = _Windows();
    addTearDown(registry.dispose);
    registerInterpreterWindowHandlers(registry, windows);
    for (final args in <List<Object?>>[
      [],
      [null],
      ['true'],
      [1],
      [true, false],
    ]) {
      await expectLater(
        registry.dispatchJavaScriptHandler('interpreterSetPinned', args),
        throwsFormatException,
      );
    }
    for (final value in [
      null,
      'floating',
      {'width': 360, 'height': 360, 'mode': 'other'},
      {'width': 360, 'height': 360, 'mode': 'floating', 'extra': true},
      {'width': 0, 'height': 360, 'mode': 'floating'},
      {'width': 360, 'height': 0, 'mode': 'normal'},
      {'width': 360.5, 'height': 360, 'mode': 'normal'},
      {'width': 4097, 'height': 360, 'mode': 'normal'},
      {'width': 360, 'height': 360, 'mode': 'floating', 'resizable': 'false'},
      {'width': 360, 'height': 360, 'mode': 'floating', 'resizable': null},
      {'width': 360, 'height': 2161, 'mode': 'floating'},
      {'width': null},
      {'height': null},
      {'mode': 'normal', 'height': 119},
      {'mode': null},
      {'x': null},
      {'y': '120'},
      {'x': 1.5},
      {'y': -32769},
      {'x': 32768},
    ]) {
      await expectLater(
        registry.dispatchJavaScriptHandler('interpreterSetWindowSize', [value]),
        throwsFormatException,
      );
    }
    expect(windows.size, isNull);
    expect(windows.pinned, false);
  });
}
