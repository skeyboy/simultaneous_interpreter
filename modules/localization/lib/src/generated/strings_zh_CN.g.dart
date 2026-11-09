///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef TranslationsZhCn = Translations; // ignore: unused_element
class Translations with BaseTranslations<AppLocale, Translations> {
	/// Returns the current translations of the given [context].
	///
	/// Usage:
	/// final t = Translations.of(context);
	static Translations of(BuildContext context) => InheritedLocaleData.of<AppLocale, Translations>(context).translations;

	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	Translations({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.zhCn,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <zh-CN>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final Translations _root = this; // ignore: unused_field

	Translations $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => Translations(meta: meta ?? this.$meta);

	// Translations

	/// zh-CN: '译员同传'
	String get appTitle => '译员同传';

	/// zh-CN: '同传工作台'
	String get workspaceTitle => '同传工作台';

	/// zh-CN: '发送 Flutter 事件'
	String get sendEvent => '发送 Flutter 事件';

	/// zh-CN: '重试'
	String get retry => '重试';

	/// zh-CN: '网页加载失败'
	String get webError => '网页加载失败';

	/// zh-CN: '此版本仅支持 Windows'
	String get unsupported => '此版本仅支持 Windows';

	/// zh-CN: 'WebView2 初始化失败，请确认已安装 Microsoft Edge WebView2 Runtime。'
	String get startupError => 'WebView2 初始化失败，请确认已安装 Microsoft Edge WebView2 Runtime。';
}

/// The flat map containing all translations for locale <zh-CN>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on Translations {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'appTitle' => '译员同传',
			'workspaceTitle' => '同传工作台',
			'sendEvent' => '发送 Flutter 事件',
			'retry' => '重试',
			'webError' => '网页加载失败',
			'unsupported' => '此版本仅支持 Windows',
			'startupError' => 'WebView2 初始化失败，请确认已安装 Microsoft Edge WebView2 Runtime。',
			_ => null,
		};
	}
}
