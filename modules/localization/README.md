# Localization

Translation sources are in `lib/i18n/*.i18n.json`. English (`en`) is the reference and fallback language. Every locale provides the same 147 keys, including the `closeConfirmation`, `common`, `developer`, `workspace`, `logs`, `web`, `native` and `microphonePermission` groups.

| Locale | Language | Dart locale |
| --- | --- | --- |
| `en` | English | `AppLocale.en` |
| `zh_CN` | 简体中文 | `AppLocale.zhCn` |
| `zh_TW` | 繁體中文 | `AppLocale.zhTw` |
| `ja` | 日本語 | `AppLocale.ja` |
| `ko` | 한국어 | `AppLocale.ko` |
| `fr` | Français | `AppLocale.fr` |
| `de` | Deutsch | `AppLocale.de` |
| `es` | Español | `AppLocale.es` |
| `ru` | Русский | `AppLocale.ru` |

Keep JSON keys and interpolation parameters such as `$error` and `$count` identical to English. Preserve API names, error codes, URLs and code samples. Language names in language-switching controls retain their original spelling.

Run `dart run slang` in this module after editing translations. This regenerates `lib/src/generated/strings*.g.dart` and registers all locales in `AppLocale` and `AppLocaleUtils.supportedLocales`. Do not edit generated files manually. Both `slang.yaml` and `build.yaml` use English as the base locale.

Flutter code can select a language with `await LocaleSettings.setLocale(AppLocale.ja)` or follow the device with `await LocaleSettings.useDeviceLocale()`. Wrap the application in `TranslationProvider` and use `Translations.of(context)` for widgets that should update on language changes.

The WebView host microphone dialog uses `microphonePermission`. Its request text interpolates `$origin`; keep this placeholder in every locale. Read translations from the dialog's build context so an open permission request follows language changes without losing the pending decision. The WebView module depends on this package directly; UI copy must not be duplicated in its Dart source.

These resources define the languages available to Flutter. The host proactively reads `recordinginitData.setlocale` from Web localStorage after page load and before microphone permission dialogs. The shared `resolveAppLanguage` and `webSettingsLanguage` helpers handle supported locale aliases and the pnuts-app settings format. The `changeLang` bridge accepts all nine locales and `system`. The bundled demo language buttons and Web resource export remain separate integrations.
