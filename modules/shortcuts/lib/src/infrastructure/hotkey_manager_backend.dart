import 'package:flutter/services.dart';
import 'package:hotkey_manager/hotkey_manager.dart';

import '../application/shortcut_coordinator.dart';

class HotkeyManagerBackend implements ShortcutBackend {
  static const _keys = [
    PhysicalKeyboardKey.f1,
    PhysicalKeyboardKey.f2,
    PhysicalKeyboardKey.f3,
    PhysicalKeyboardKey.f4,
    PhysicalKeyboardKey.f5,
    PhysicalKeyboardKey.f6,
    PhysicalKeyboardKey.f7,
    PhysicalKeyboardKey.f8,
    PhysicalKeyboardKey.f9,
    PhysicalKeyboardKey.f10,
    PhysicalKeyboardKey.f11,
    PhysicalKeyboardKey.f12,
    PhysicalKeyboardKey.f13,
    PhysicalKeyboardKey.f14,
    PhysicalKeyboardKey.f15,
    PhysicalKeyboardKey.f16,
    PhysicalKeyboardKey.f17,
    PhysicalKeyboardKey.f18,
    PhysicalKeyboardKey.f19,
    PhysicalKeyboardKey.f20,
    PhysicalKeyboardKey.f21,
    PhysicalKeyboardKey.f22,
    PhysicalKeyboardKey.f23,
    PhysicalKeyboardKey.f24,
  ];
  @override
  Future<void> reset() => hotKeyManager.unregisterAll();
  @override
  Future<Object> register(
    Map<String, Object?> binding,
    void Function() pressed,
  ) async {
    final key = binding['key'] as Map;
    final hotKey = HotKey(
      key: _keys[int.parse((key['code'] as String).substring(1)) - 1],
      modifiers: [
        for (final modifier in key['modifiers'] as List)
          switch (modifier) {
            'Control' => HotKeyModifier.control,
            'Alt' => HotKeyModifier.alt,
            _ => HotKeyModifier.shift,
          },
      ],
      scope: HotKeyScope.system,
    );
    await hotKeyManager.register(hotKey, keyDownHandler: (_) => pressed());
    return hotKey;
  }

  @override
  Future<void> unregister(Object handle) =>
      hotKeyManager.unregister(handle as HotKey);
}
