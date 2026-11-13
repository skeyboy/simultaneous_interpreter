/// The Web owns action names; native code only interprets the keyboard chord.
class WebShortcutBinding {
  const WebShortcutBinding(this.action, this.codes);
  final String action;
  final List<int> codes;

  Map<String, Object?> toNative() => {'action': action, 'codes': codes};

  static const modifiers = {
    'Ctrl': 0x11,
    'Alt': 0x12,
    'Shift': 0x10,
    'Meta': 0x5b,
  };
  static const keys = {
    'Space': 0x20,
    'Enter': 0x0d,
    'Escape': 0x1b,
    'Tab': 0x09,
    'Backspace': 0x08,
    'Delete': 0x2e,
    'Insert': 0x2d,
    'Home': 0x24,
    'End': 0x23,
    'PageUp': 0x21,
    'PageDown': 0x22,
    'ArrowLeft': 0x25,
    'ArrowUp': 0x26,
    'ArrowRight': 0x27,
    'ArrowDown': 0x28,
    'CapsLock': 0x14,
    'NumLock': 0x90,
    'ScrollLock': 0x91,
    'Pause': 0x13,
    'PrintScreen': 0x2c,
    '`': 0xc0,
    '-': 0xbd,
    '=': 0xbb,
    'Plus': 0xbb,
    '[': 0xdb,
    ']': 0xdd,
    '\\': 0xdc,
    ';': 0xba,
    "'": 0xde,
    ',': 0xbc,
    '.': 0xbe,
    '/': 0xbf,
  };

  static int? keyCode(String key) {
    if (RegExp(r'^[A-Z0-9]$').hasMatch(key)) return key.codeUnitAt(0);
    if (RegExp(r'^F([1-9]|1[0-9]|2[0-4])$').hasMatch(key)) {
      return 0x70 + int.parse(key.substring(1)) - 1;
    }
    return keys[key];
  }
}

class WebShortcutFault implements Exception {
  const WebShortcutFault(this.reason, [this.action]);
  final String reason;
  final String? action;
  Map<String, Object?> get result => {
    'success': false,
    'errors': [
      {if (action != null) 'action': action, 'reason': reason},
    ],
  };
}

class WebShortcutConfiguration {
  const WebShortcutConfiguration(this.enabled, this.bindings);
  final bool enabled;
  final List<WebShortcutBinding> bindings;

  factory WebShortcutConfiguration.parse(Object? input) {
    if (input is! Map ||
        input['enabled'] is! bool ||
        input['bindings'] is! List) {
      throw const WebShortcutFault('invalid_request');
    }
    final items = input['bindings'] as List;
    if (items.length > 128) throw const WebShortcutFault('invalid_request');
    final actions = <String>{}, chords = <String>{};
    final bindings = <WebShortcutBinding>[];
    for (final item in items) {
      if (item is! Map || item['action'] is! String) {
        throw const WebShortcutFault('invalid_request');
      }
      final action = item['action'] as String;
      if (action.trim().isEmpty ||
          action.length > 128 ||
          action.contains('\u0000') ||
          !actions.add(action) ||
          item['modifiers'] is! List ||
          item['keys'] is! List) {
        throw WebShortcutFault('invalid_request', action);
      }
      final codes = <int>[];
      for (final modifier in item['modifiers'] as List) {
        final code = WebShortcutBinding.modifiers[modifier];
        if (code == null)
          throw WebShortcutFault('unsupported_combination', action);
        codes.add(code);
      }
      for (final key in item['keys'] as List) {
        final code = key is String ? WebShortcutBinding.keyCode(key) : null;
        if (code == null)
          throw WebShortcutFault('unsupported_combination', action);
        codes.add(code);
      }
      // Current Web editor supports a single key or a two-key simultaneous chord.
      if (codes.isEmpty ||
          codes.length > 2 ||
          codes.toSet().length != codes.length) {
        throw WebShortcutFault('unsupported_combination', action);
      }
      codes.sort();
      if (!chords.add(codes.join(',')))
        throw WebShortcutFault('occupied', action);
      bindings.add(WebShortcutBinding(action, List.unmodifiable(codes)));
    }
    return WebShortcutConfiguration(
      input['enabled'] as bool,
      List.unmodifiable(bindings),
    );
  }
}
