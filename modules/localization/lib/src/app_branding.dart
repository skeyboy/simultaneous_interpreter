import 'dart:ui';

import 'package:flutter/foundation.dart';

/// Windows supplies this name before any UI opens. Web language changes do not
/// change the product identity. The fallback also supports widget previews.
class AppBranding {
  static String? _windowsTitle;

  static void useWindowsTitle(String title) => _windowsTitle = title;

  static String get title =>
      _windowsTitle ?? titleForLocale(PlatformDispatcher.instance.locale);

  static String titleForLocale(Locale locale, {bool debug = kDebugMode}) {
    var name = 'Simultaneous Interpreter';
    if (locale.languageCode == 'zh') {
      final traditional =
          locale.scriptCode == 'Hant' ||
          (locale.scriptCode != 'Hans' &&
              const {'TW', 'HK', 'MO'}.contains(locale.countryCode));
      name = traditional ? '譯員同傳' : '译员同传';
    }
    return '$name${debug ? ' Debug' : ''}';
  }

  static String inText(String text, String translatedName) =>
      text.replaceAll(translatedName, title);
}
