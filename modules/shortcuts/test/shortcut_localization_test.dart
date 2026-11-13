import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_localization/interpreter_localization.dart';
import 'package:interpreter_shortcuts/interpreter_shortcuts.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';

void main() {
  test(
    'public errors follow all supported locales without changing error code',
    () async {
      final initial = LocaleSettings.currentLocale;
      addTearDown(() => LocaleSettings.setLocale(initial));
      final messages = <String>{};
      for (final locale in AppLocale.values) {
        await LocaleSettings.setLocale(locale);
        final registry = BridgeRegistry();
        ShortcutBridgeModuleBindings(
          shortcutBridgeApi: ShortcutBridgeApi((_, _) async {
            throw const BridgeFault(
              'SHORTCUT_CONFLICT',
              'internal english diagnostic',
            );
          }),
        ).registerInto(registry);
        final result = await registry.dispatch('shortcutBridge', {
          'key': 'shortcut.bind',
          'data': {},
        });
        final error = result['error'] as Map;
        expect(error['code'], 'SHORTCUT_CONFLICT');
        expect(error['message'], t.shortcuts.conflict);
        messages.add(error['message'] as String);
        registry.dispose();
      }
      expect(messages.length, AppLocale.values.length);
    },
  );
}
