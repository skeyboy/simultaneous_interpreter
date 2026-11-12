import 'dart:convert';

import 'generated/strings.g.dart';

/// Resolve supported Web language codes without silently falling back to English.
AppLocale? resolveAppLanguage(String value) {
  final tag = value.trim().replaceAll('_', '-').toLowerCase();
  if (!RegExp(r'^[a-z]{2,3}(?:-[a-z0-9]{2,8})*$').hasMatch(tag)) return null;
  final parts = tag.split('-');
  if (parts.first == 'zh') {
    if (parts.contains('hant')) return AppLocale.zhTw;
    if (parts.contains('hans')) return AppLocale.zhCn;
    return parts.any(const {'tw', 'hk', 'mo'}.contains)
        ? AppLocale.zhTw
        : AppLocale.zhCn;
  }
  for (final locale in AppLocale.values) {
    if (locale.languageCode == parts.first) return locale;
  }
  return null;
}

/// pnuts-app stores Web settings as recordinginitData, with setlocale inside.
/// Some WebView platforms return an additional JSON string envelope.
String? webSettingsLanguage(Object? value) {
  try {
    for (var depth = 0; depth < 2 && value is String; depth++) {
      value = jsonDecode(value);
    }
    if (value is! Map) return null;
    final language = value['setlocale'];
    return language is String && language.trim().isNotEmpty
        ? language.trim()
        : null;
  } on FormatException {
    return null;
  }
}
