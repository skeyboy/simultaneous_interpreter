import 'package:interpreter_localization/interpreter_localization.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';

/// Shared by the direct JS handler and the key/data bridge method.
Future<Map<String, Object?>> changeAppLanguage(Object? data) async {
  if (data is! List || data.isEmpty || data.first is! String) {
    throw const FormatException(
      'Expected a non-empty language array, e.g. ["en"]',
    );
  }
  final lang = (data.first as String).trim().replaceAll('_', '-').toLowerCase();
  final followDevice = lang == 'system';
  final locale = resolveAppLanguage(lang);
  if (!followDevice && locale == null) {
    throw const FormatException('Unsupported language');
  }
  final applied = followDevice
      ? await LocaleSettings.useDeviceLocale()
      : await LocaleSettings.setLocale(locale!);
  return {
    'lang': applied.flutterLocale.toLanguageTag(),
    'followDevice': followDevice,
  };
}

void registerLanguageHandler(BridgeRegistry registry) {
  registry.registerRawCallback('changeLang', (arguments) {
    // callHandler('changeLang', 'en') arrives as ['en']; passing ['en']
    // explicitly arrives as [['en']]. Check emptiness before reading either.
    final data = arguments.isNotEmpty && arguments.first is List
        ? arguments.first
        : arguments;
    return changeAppLanguage(data);
  });
}
