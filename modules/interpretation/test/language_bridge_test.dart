import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_localization/interpreter_localization.dart';
import 'package:interpreter_logging/logging.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_interpretation/src/application/language_bridge.dart';
import 'package:interpreter_interpretation/src/application/workspace_bridge.dart';
import 'workspace_bridge_test.dart' show FakeAppInfo, FakeWindows;

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() async {
    binding.platformDispatcher.clearLocalesTestValue();
    await LocaleSettings.useDeviceLocale();
  });

  test(
    'direct handler safely reads the first language from either array shape',
    () async {
      final registry = BridgeRegistry();
      registerLanguageHandler(registry);
      addTearDown(registry.dispose);
      for (final entry in {
        'en': AppLocale.en,
        'zh-CN': AppLocale.zhCn,
        'en_US': AppLocale.en,
        'zh_CN': AppLocale.zhCn,
        'zh-TW': AppLocale.zhTw,
        'zh_Hant': AppLocale.zhTw,
        'zh-Hant-HK': AppLocale.zhTw,
        'zh-Hans': AppLocale.zhCn,
        'ja-JP': AppLocale.ja,
        'ko_KR': AppLocale.ko,
        'fr-CA': AppLocale.fr,
        'de-DE': AppLocale.de,
        'es-ES': AppLocale.es,
        'ru-RU': AppLocale.ru,
      }.entries) {
        for (final args in <List<Object?>>[
          [entry.key],
          [
            [entry.key],
          ],
          [entry.key, null],
        ]) {
          final result = await registry.dispatchJavaScriptHandler(
            'changeLang',
            args,
          );
          expect(LocaleSettings.currentLocale, entry.value);
          expect(result, {
            'lang': entry.value.flutterLocale.toLanguageTag(),
            'followDevice': false,
          });
        }
      }
      final before = LocaleSettings.currentLocale;
      for (final args in <List<Object?>>[
        [],
        [null],
        [[]],
        [
          [null],
        ],
        [1],
        [{}],
        ['it'],
        [''],
        [null, 'en'],
        [
          [[], 'en'],
        ],
      ]) {
        await expectLater(
          registry.dispatchJavaScriptHandler('changeLang', args),
          throwsFormatException,
        );
        expect(LocaleSettings.currentLocale, before);
      }
    },
  );

  test(
    'Web settings use recordinginitData.setlocale and tolerate bad data',
    () {
      expect(webSettingsLanguage('{"setlocale":"ja"}'), 'ja');
      expect(webSettingsLanguage('"{\\"setlocale\\":\\"zh-TW\\"}"'), 'zh-TW');
      expect(webSettingsLanguage({'setlocale': ' fr-CA '}), 'fr-CA');
      for (final invalid in [
        null,
        '',
        '{',
        'null',
        '[]',
        '{}',
        '"en"',
        '{"setlocale":false}',
        '{"setlocale":[]}',
        '{"setlocale":" "}',
      ]) {
        expect(webSettingsLanguage(invalid), isNull, reason: '$invalid');
      }
      expect(resolveAppLanguage('it-IT'), isNull);
      expect(resolveAppLanguage('not a language'), isNull);
    },
  );

  test(
    'system defaults and reset use the device locale, with English fallback',
    () async {
      for (final locale in [
        const Locale('en', 'US'),
        const Locale('zh', 'CN'),
        const Locale('zh', 'TW'),
        const Locale('ja', 'JP'),
        const Locale('fr', 'FR'),
        const Locale('it', 'IT'),
      ]) {
        binding.platformDispatcher.localesTestValue = [locale];
        await LocaleSettings.useDeviceLocale();
        final expected =
            resolveAppLanguage(locale.toLanguageTag()) ?? AppLocale.en;
        expect(LocaleSettings.currentLocale, expected);
        await changeAppLanguage([expected == AppLocale.en ? 'zh-CN' : 'en']);
        final result = await changeAppLanguage(['system']);
        expect(LocaleSettings.currentLocale, expected);
        expect(result['followDevice'], true);
        expect(result['lang'], expected.flutterLocale.toLanguageTag());
      }
    },
  );

  testWidgets(
    'key/data array updates visible Flutter translations and rejects empty arrays',
    (tester) async {
      await LocaleSettings.setLocale(AppLocale.zhCn);
      await tester.pumpWidget(
        TranslationProvider(
          child: Builder(
            builder: (context) => Directionality(
              textDirection: TextDirection.ltr,
              child: Text(Translations.of(context).workspaceTitle),
            ),
          ),
        ),
      );
      expect(find.text('同传工作台'), findsOneWidget);
      final bridge = BridgeDispatcher();
      WorkspaceBridgeModuleBindings(
        systemBridgeApi: SystemBridgeApi(FakeAppInfo()),
        windowBridgeApi: WindowBridgeApi(FakeWindows()),
        logBridgeApi: LogBridgeApi(AppLogger()),
        echoBridgeApi: EchoBridgeApi(),
      ).registerMethods('interpreterBridge', bridge);
      final reply = await tester.runAsync(
        () => bridge.dispatch({
          'key': 'changeLang',
          'data': ['en'],
        }),
      );
      await tester.pump();
      expect(reply, {
        'ok': true,
        'result': {'lang': 'en', 'followDevice': false},
      });
      expect(find.text('Interpretation workspace'), findsOneWidget);
      for (final data in [
        null,
        [],
        [null],
        ['it'],
        {'lang': 'en'},
      ]) {
        final invalid = await bridge.dispatch({
          'key': 'changeLang',
          'data': data,
        });
        expect((invalid['error'] as Map)['code'], 'INVALID_REQUEST');
        expect(LocaleSettings.currentLocale, AppLocale.en);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
