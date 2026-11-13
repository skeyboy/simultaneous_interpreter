import 'dart:convert';

import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';

class ShortcutBinding {
  static final _id = RegExp(r'^[A-Za-z][A-Za-z0-9_.-]{0,63}$');

  static Map<String, Object?> normalize(Object? input) {
    if (input is! Map ||
        input['id'] is! String ||
        !_id.hasMatch(input['id'] as String)) {
      throw const FormatException('Expected a stable binding id');
    }
    if (input['scope'] != 'global' ||
        input['lifetime'] != 'application' ||
        input['target'] != 'business.main' ||
        (input['trigger'] ?? 'keyDown') != 'keyDown') {
      throw const BridgeFault(
        'UNSUPPORTED_SCOPE',
        'Global main-page shortcuts only',
      );
    }
    final key = input['key'];
    final action = input['action'];
    if (key is! Map ||
        action is! Map ||
        action['kind'] != 'web' ||
        action['id'] is! String ||
        !_id.hasMatch(action['id'] as String)) {
      throw const FormatException('Invalid key or demo action');
    }
    final code = key['code'];
    final modifiers = key['modifiers'];
    if (code is! String ||
        !RegExp(r'^F([1-9]|1[0-9]|2[0-4])$').hasMatch(code) ||
        code == 'F12' ||
        modifiers is! List ||
        modifiers.isEmpty ||
        modifiers.length > 3 ||
        modifiers.toSet().length != modifiers.length ||
        modifiers.any(
          (value) => !['Control', 'Alt', 'Shift'].contains(value),
        ) ||
        !modifiers.any((value) => value == 'Control' || value == 'Alt')) {
      throw const BridgeFault(
        'UNSUPPORTED_KEY',
        'Use Control/Alt + F1–F24, excluding F12',
      );
    }
    final label = input['label'] ?? input['id'];
    final enabled = input['enabled'] ?? true;
    final throttle = input['throttleMs'] ?? 300;
    if (label is! String ||
        label.length > 128 ||
        enabled is! bool ||
        throttle is! int ||
        throttle < 100 ||
        throttle > 2000 ||
        jsonEncode(action['params']).length > 16384) {
      throw const FormatException('Invalid binding fields');
    }
    return {
      'id': input['id'],
      'label': label,
      'scope': 'global',
      'lifetime': 'application',
      'target': 'business.main',
      'key': {
        'code': code,
        'modifiers': [
          for (final modifier in ['Control', 'Alt', 'Shift'])
            if (modifiers.contains(modifier)) modifier,
        ],
      },
      'action': {
        'kind': 'web',
        'id': action['id'],
        'params': jsonDecode(jsonEncode(action['params'])),
      },
      'enabled': enabled,
      'trigger': 'keyDown',
      'throttleMs': throttle,
    };
  }
}
