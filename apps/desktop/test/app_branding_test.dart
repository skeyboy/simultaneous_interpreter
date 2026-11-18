import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_localization/interpreter_localization.dart';

void main() {
  test('Windows display language determines product name and build suffix', () {
    for (final locale in [const Locale('zh', 'CN'), const Locale('zh', 'SG')]) {
      expect(AppBranding.titleForLocale(locale, debug: false), '译员同传');
    }
    for (final locale in [
      const Locale('zh', 'TW'),
      const Locale('zh', 'HK'),
      const Locale('zh', 'MO'),
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
    ]) {
      expect(AppBranding.titleForLocale(locale, debug: false), '譯員同傳');
    }
    for (final locale in [
      const Locale('en', 'US'),
      const Locale('ru'),
      const Locale('ja'),
      const Locale('ar'),
    ]) {
      expect(
        AppBranding.titleForLocale(locale, debug: false),
        'Simultaneous Interpreter',
      );
      expect(
        AppBranding.titleForLocale(locale, debug: true),
        'Simultaneous Interpreter Debug',
      );
    }
    expect(
      AppBranding.titleForLocale(const Locale('zh', 'CN'), debug: true),
      '译员同传 Debug',
    );
    expect(
      AppBranding.titleForLocale(const Locale('zh', 'TW'), debug: true),
      '譯員同傳 Debug',
    );
  });
}
