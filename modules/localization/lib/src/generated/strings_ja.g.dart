///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:slang/generated.dart';
import 'strings.g.dart';

// Path: <root>
class TranslationsJa extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsJa({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.ja,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <ja>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsJa _root = this; // ignore: unused_field

	@override 
	TranslationsJa $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsJa(meta: meta ?? this.$meta);

	// Translations
	@override String get appTitle => '同時通訳';
	@override String get workspaceTitle => '通訳ワークスペース';
	@override String get sendEvent => 'Flutter イベントを送信';
	@override String get retry => '再試行';
	@override String get webError => 'Web ページを読み込めませんでした';
	@override String get unsupported => 'このバージョンは Windows のみに対応しています';
	@override String get startupError => 'WebView2 の初期化に失敗しました。Microsoft Edge WebView2 Runtime がインストールされているか確認してください。';
	@override late final _Translations$closeConfirmation$ja closeConfirmation = _Translations$closeConfirmation$ja._(_root);
	@override late final _Translations$common$ja common = _Translations$common$ja._(_root);
	@override late final _Translations$developer$ja developer = _Translations$developer$ja._(_root);
	@override late final _Translations$workspace$ja workspace = _Translations$workspace$ja._(_root);
	@override late final _Translations$logs$ja logs = _Translations$logs$ja._(_root);
	@override late final _Translations$web$ja web = _Translations$web$ja._(_root);
	@override late final _Translations$native$ja native = _Translations$native$ja._(_root);
	@override late final _Translations$microphonePermission$ja microphonePermission = _Translations$microphonePermission$ja._(_root);
	@override late final _Translations$shortcuts$ja shortcuts = _Translations$shortcuts$ja._(_root);
}

// Path: closeConfirmation
class _Translations$closeConfirmation$ja extends Translations$closeConfirmation$en {
	_Translations$closeConfirmation$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get title => '同時通訳のウィンドウを閉じますか？';
	@override String get description => 'システムトレイに最小化すると、メインウィンドウのページとローカルサービスは実行を継続します。他のウィンドウには影響しません。アプリを終了すると、すべてのウィンドウを閉じ、ローカルサービスを停止します。';
	@override String get skipForSession => '今回の起動中は再確認しない';
	@override String get skipForSessionHint => 'メインウィンドウを閉じるときにシステムトレイに最小化する';
	@override String get cancel => 'キャンセル';
	@override String get exit => 'アプリを終了';
	@override String get minimizeToTray => 'トレイに最小化';
}

// Path: common
class _Translations$common$ja extends Translations$common$en {
	_Translations$common$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get openLogs => 'ログを表示';
	@override String get languageToggle => '中文 / English';
	@override String get refreshPage => '再読み込み';
	@override String get goBack => '戻る';
}

// Path: developer
class _Translations$developer$ja extends Translations$developer$en {
	_Translations$developer$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get title => '同時通訳 · 開発用起動ページ';
	@override String get heading => '開発モード';
	@override String get description => 'ローカルの HTML ディレクトリを選択するか、Web URL を入力してアプリを開きます。';
	@override String get directory => 'HTML ディレクトリ';
	@override String get directoryHint => '空欄で内蔵デモを使用するか、ディレクトリの絶対パスを入力してください';
	@override String get starting => '起動中…';
	@override String get start => 'サービスを起動してアプリを開く';
	@override String get url => 'Web URL';
	@override String get urlHint => '例：http://localhost:5173 または https://example.com';
	@override String get invalidUrl => '有効な HTTP/HTTPS の Web URL を入力してください（例：http://localhost:5173）';
	@override String get loadUrl => 'Web ページを読み込む';
}

// Path: workspace
class _Translations$workspace$ja extends Translations$workspace$en {
	_Translations$workspace$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get registerRuntime => 'runtimeBridge を登録';
	@override String get removeRuntime => 'runtimeBridge を削除';
	@override String get noJsCall => 'JS はまだ呼び出されていません';
	@override String logsFailed({required Object error}) => 'ログを開けませんでした：${error}';
	@override String sendFailed({required Object error}) => 'メッセージを送信できませんでした：${error}';
	@override String get messageSent => 'Web ページにメッセージを送信しました';
	@override String get sendMessage => 'Flutter → JS メッセージ';
}

// Path: logs
class _Translations$logs$ja extends Translations$logs$en {
	_Translations$logs$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get title => '同時通訳 · ログ';
	@override String readFailed({required Object error}) => 'ログを読み取れませんでした：${error}';
	@override String get resume => '再開';
	@override String get pause => '一時停止';
	@override String get clear => '表示をクリア';
	@override String get search => 'メッセージ、ソース、ウィンドウ ID を検索';
	@override String get allLevels => 'すべてのレベル';
	@override String summary({required Object count}) => '${count} 件を表示 · 最大 1000 件をキャッシュ · 新しい順';
	@override String get empty => '一致するログはありません';
	@override String get window => 'ウィンドウ';
}

// Path: web
class _Translations$web$ja extends Translations$web$en {
	_Translations$web$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get pageTitle => '同時通訳 · ブリッジデモ';
	@override String get heading => 'Flutter ↔ Web ブリッジデモ';
	@override String get bridgeWaiting => 'ブリッジの準備を待っています…';
	@override String get microphoneHeading => 'マイクのハードウェア確認';
	@override String get microphoneDescription => 'マイクの音声トラックと入力レベルをローカルで確認します。音声の保存、アップロード、再生は行いません。話してレベルを確認してください。手動の確認は 30 秒後に自動停止します。';
	@override String get microphoneStart => '確認を開始';
	@override String get microphoneStop => '停止して解放';
	@override String get microphoneVerify => '自動検証（2 秒後に解放）';
	@override String get microphoneIdle => '未確認';
	@override String get inputLevel => '入力レベル';
	@override String get microphonePrompt => '確認を開始してマイクへのアクセスを要求します';
	@override String get promiseHeading => 'JS → Flutter：ネイティブ Promise と SDK';
	@override String get promiseDescription => '最初に interpreter.ready() を待ちます。ネイティブの callHandler は {ok, result/error} を返します。SDK の call は result を返し、失敗時は code を持つ Error をスローします。';
	@override String get rawCall => 'ネイティブ callHandler：ウィンドウ状態';
	@override String get rawError => 'ネイティブエラー：INVALID_REQUEST';
	@override String get sdkError => 'SDK エラー：METHOD_NOT_FOUND';
	@override String get appInfo => 'アプリ情報を取得';
	@override String get ping => 'Ping をテスト';
	@override String get complex => '中国語テキストとネストしたオブジェクト';
	@override String get array => '配列';
	@override String get empty => 'data を省略（既定値は {}）';
	@override String get nullData => '明示的な null（null を返す）';
	@override String get handlersHeading => '名前付き handler と動的登録';
	@override String get handlersDescription => '複数 handler の検証では windowBridge、logBridge、echoBridge（key: invoke）を呼び出し、logBridge からウィンドウのメソッドを呼べないことを確認します。動的 handler は Flutter ツールバーの拡張ボタンで登録してください。削除して再度呼び出すと失敗を確認できます。';
	@override String get multiHandler => '複数 handler を検証';
	@override String get runtimeHandler => 'runtimeBridge を呼び出す';
	@override String get openLogs => 'ログを表示';
	@override String get writeLog => 'JS ログを送信（null を返す）';
	@override String get windowsHeading => 'ネイティブウィンドウ';
	@override String get newWindow => 'ネイティブウィンドウを作成';
	@override String get customWindow => 'パラメーター付きウィンドウを作成';
	@override String get windowContext => '現在のウィンドウの作成パラメーターを取得';
	@override String get pinWindow => '現在のウィンドウを最前面に固定';
	@override String get unpinWindow => '最前面固定を解除';
	@override String get restoreNormal => '通常ウィンドウに戻す（位置とサイズのキャッシュを使用）';
	@override String get pinDescription => '固定ボタンは interpreterSetPinned を直接呼び出します。引数はブール値 1 つで、true は固定、false は解除です。';
	@override String get width => '幅';
	@override String get height => '高さ';
	@override String get keep => '維持';
	@override String get automatic => '自動／キャッシュ';
	@override String get windowMode => 'ウィンドウモード';
	@override String get keepMode => '現在のモードを維持';
	@override String get floating => 'floating（フローティングウィンドウ）';
	@override String get normal => 'normal（通常ウィンドウ）';
	@override String get resizePolicy => 'フローティング時のサイズ変更設定';
	@override String get keepResize => '現在の設定を維持（フローティング開始時は既定で無効）';
	@override String get allowResize => 'サイズ変更を許可';
	@override String get disableResize => 'サイズ変更を禁止';
	@override String get resize => 'ウィンドウサイズを変更';
	@override String get sizeDescription => 'interpreterSetWindowSize の全フィールドは省略可能です。幅と高さは Web ビューポートの論理ピクセル（innerWidth/innerHeight）で、Flutter ツールバーとステータス領域を含みません。X/Y はウィンドウ外枠の左上の物理スクリーン座標です。初回のフローティング位置は右上から 24 論理ピクセルの余白を取ります。通常モードに戻る際は、キャッシュした位置とサイズを復元してから指定位置を適用します。';
	@override String get modeDescription => '空欄のフィールドは送信しません。normal への切り替え時は位置、サイズ、操作機能を復元し、指定した幅と高さを適用します。floating は既定で最前面固定、ドラッグ可能、サイズ変更不可です。サイズ変更の許可は最前面固定とは独立して、端からのサイズ変更を有効にします。';
	@override String get normalDescription => 'normal は常にサイズ変更を許可し、タイトルバー、システムメニュー、最大化・最小化・閉じる操作を復元します。resizable: false は floating モードでのみ有効です。';
	@override String get windowState => 'SDK：ウィンドウ状態';
	@override String get windowTest => 'ウィンドウ機能を検証';
	@override String get windowTestDescription => '検証では現在の最前面固定を切り替えて元に戻し、中国語のパラメーター付き子ウィンドウを作成します。子ウィンドウで作成パラメーターを取得し、終了後に手動で閉じてください。';
	@override String get languageHeading => 'アプリの言語';
	@override String get languageDescription => 'changeLang は言語配列の最初の項目（例：[\'en\']）でアプリの言語を切り替えます。既定では端末の言語に従い、system でこの設定に戻せます。中国語と英語に対応し、フォールバックは英語です。';
	@override String get chinese => '中文';
	@override String get systemLanguage => '端末の言語に従う';
	@override String get results => '呼び出し結果';
	@override String get waiting => '呼び出し待ち…';
	@override String get messagesHeading => 'Flutter → JS：receiveFlutter';
	@override String get messagesDescription => 'Flutter ツールバーのメッセージまたはカウンターボタンをクリックすると {key, data} を表示します。key に応じて native.message / native.counter を処理します。送信はスクリプトの実行のみを確認し、Web 側の処理の応答は待ちません。';
	@override String get listen => '受信を開始';
	@override String get unlisten => '受信を停止';
	@override String get counter => 'ネイティブカウント：';
	@override String get noMessages => 'Flutter メッセージはまだありません';
	@override String get listening => 'receiveFlutter を受信中';
	@override String get notListening => '受信を停止しました。「受信を開始」で再開できます';
	@override String get parameterWindow => '同時通訳 · パラメーターウィンドウ';
	@override String get testWindow => '同時通訳 · ウィンドウ検証';
	@override String get runtimeHint => '最初に Flutter ツールバーの拡張ボタンで runtimeBridge を登録してください。削除して再度呼び出すと失敗を確認できます。';
	@override String get bridgeReady => 'ブリッジの準備ができました';
	@override String get bridgeUnavailable => 'ブリッジを利用できません。Flutter ワークスペースでこのページを開いてください。';
	@override String get userStopped => 'ユーザーが停止しました';
	@override String get microphonePassed => '確認に成功し、マイクを解放しました';
	@override String get microphoneStopped => '確認を停止しました';
	@override String get microphoneRequesting => 'マイクへのアクセスを要求中…';
	@override String get insecureContext => 'アプリのローカルデモまたは有効な HTTPS ページを開いてください';
	@override String get permissionTimeout => '権限の要求がタイムアウトしました。停止して再試行してください。';
	@override String get deviceDisconnected => 'デバイスが切断されました';
	@override String get microphoneActive => 'マイクを開きました。話してレベルを確認してください';
	@override String get verificationComplete => '自動検証が完了しました';
	@override String get checkComplete => '30 秒間の確認が完了しました';
	@override String get levelUnavailable => '音声トラックを開きました。この環境ではレベルを表示できません';
	@override String get permissionDenied => 'Windows のマイクとデスクトップアプリのアクセス設定、サイトの権限、iframe ポリシーを確認してください';
	@override String get deviceMissing => 'マイクが見つかりません。デバイスを接続して再試行してください。';
	@override String get deviceUnreadable => 'デバイスを読み取れません。ドライバーや他のアプリで使用中でないか確認してください。';
	@override String get microphoneFailed => '確認に失敗しました';
	@override String get pageHidden => 'ページが非表示になりました';
	@override String get shortcutHeading => 'Shortcut settings · Debug';
	@override String get shortcutDescription => 'Use simulated settings tests or real system hotkeys. Native bindings are saved independently and restored when this Debug demo starts again. Actions toggle demo state only; no translation service is started.';
	@override String get shortcutMode => 'Test mode';
	@override String get shortcutSimulated => 'Simulated · no system registration';
	@override String get shortcutNative => 'Native · global hotkeys';
	@override String get shortcutConnect => 'Connect native backend';
	@override String get shortcutAction => 'Demo action';
	@override String get shortcutInterpretation => 'Toggle demo interpretation';
	@override String get shortcutSubtitle => 'Toggle demo subtitles';
	@override String get shortcutKey => 'Function key';
	@override String get shortcutRecord => 'Record shortcut';
	@override String get shortcutRecordHint => 'Click Record, then press Ctrl/Alt + F-key; Esc cancels';
	@override String get shortcutCheck => 'Check conflicts';
	@override String get shortcutSave => 'Save / update selected action';
	@override String get shortcutEnable => 'Enable / disable selected action';
	@override String get shortcutDelete => 'Delete selected binding';
	@override String get shortcutRetry => 'Retry registration';
	@override String get shortcutRefresh => 'Read bindings / results';
	@override String get shortcutSimulationTests => 'Simulated failure and restore tests';
	@override String get shortcutSimulationHint => 'Simulation is isolated from system hotkeys and native settings. Restore recreates a service from an in-memory snapshot; refreshing this page clears simulated settings.';
	@override String get shortcutFailure => 'Next simulated save failure';
	@override String get shortcutFailureOccupied => 'System combination unavailable';
	@override String get shortcutFailureStore => 'Settings write failed';
	@override String get shortcutInject => 'Inject failure';
	@override String get shortcutRestore => 'Simulate service restart';
	@override String get shortcutSimFire => 'Simulate selected action';
	@override String get shortcutVerify => 'Run isolated simulated suite';
	@override String get shortcutNativeTests => 'Native tests: focus, background and persistence';
	@override String get shortcutNativeStep1 => 'Choose Native mode and save a binding. Assign the same key to the other action to check the conflict message. A disabled binding keeps its key reservation; delete or change it to release that reservation.';
	@override String get shortcutNativeStep2 => 'Press the saved key with the WebView focused, then while another app is focused, then minimized or hidden to the tray. Each accepted action must update the native counter without restoring the window.';
	@override String get shortcutNativeStep3 => 'Refresh this page, then exit and restart the Debug app. Open the built-in demo and press the saved key without saving again.';
	@override String get shortcutNativeStep4 => 'Read results after 1, 5 and 30 minutes in the background. Compare fired/complete records and focus state. Disabled/deleted bindings must stop responding; delete test bindings when finished.';
	@override String get shortcutBindings => 'Bindings and native execution history';
	@override String get shortcutResults => 'Test result';
	@override String get shortcutEvents => 'Web action counters and events';
	@override String get shortcutNativeHint => 'Real system registration in the Debug main window. Saved bindings stay active in simulation mode too; disable or delete them explicitly to release them.';
	@override String get shortcutConflict => 'This combination is already configured for another action. View saved bindings and change or delete the existing binding; this change was not saved.';
	@override String get shortcutOccupied => 'System registration failed: the combination may be reserved or used by another app. Choose another key or retry after releasing it. Existing settings are retained.';
	@override String get shortcutSaveFailed => 'Settings could not be saved. The previous binding is retained; inspect the results for cleanup errors.';
	@override String get shortcutRevision => 'Settings changed. Read the latest bindings and save again.';
	@override String get shortcutInvalidKey => 'Use Ctrl and/or Alt with F1–F24, excluding F12. Win/Meta and modifier-only bindings are unsupported.';
	@override String get shortcutNotReady => 'The web page is not ready. Reconnect after it finishes loading.';
	@override String get shortcutPrecheck => 'No configured conflict found. System availability is checked only when saving.';
	@override String get shortcutSaved => 'Native binding saved. Check registration and delivery status below.';
	@override String get shortcutSimSaved => 'Simulated binding saved; no system registration was made.';
	@override String get shortcutSelectSaved => 'Save the selected demo action first.';
	@override String get shortcutNativeUnavailable => 'Native tests require the built-in assets demo in the Debug main window. Simulation remains available; read backend results if initialization failed.';
	@override String get webShortcutHeading => 'Web-driven shortcuts · Debug';
	@override String get webShortcutDescription => 'The Web sends the complete configuration on startup and after edits. The app binds keys and returns the matching action. Input focus pauses registration.';
	@override String get webShortcutConfig => 'Configuration (enabled, bindings)';
	@override String get webShortcutApply => 'Apply configuration';
	@override String get webShortcutPause => 'Pause / resume';
	@override String get webShortcutHint => 'Initially disabled. Set enabled to true and apply to test F20; action names and keys are editable. Changes replace all bindings for this page.';
	@override String get webShortcutEvents => 'Actions received from the app';
	@override String get webShortcutLegacy => 'The section below exercises the separate persistent shortcut API.';
}

// Path: native
class _Translations$native$ja extends Translations$native$en {
	_Translations$native$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get showMain => 'メインウィンドウを表示';
	@override String get exit => 'アプリを終了';
	@override String get secondaryTitle => '同時通訳 · サブウィンドウ';
}

// Path: microphonePermission
class _Translations$microphonePermission$ja extends Translations$microphonePermission$en {
	_Translations$microphonePermission$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get title => 'マイクの使用許可';
	@override String get blockedTitle => 'マイクへのアクセス制限';
	@override String request({required Object origin}) => '${origin}\n音声取得のためマイクの使用を求めています。';
	@override String get blockedDescription => 'Windows のプライバシー設定でマイクとデスクトップアプリのアクセスを有効にし、再試行してください。';
	@override String get description => '許可はアプリの再起動後も保持されます。Windows のマイクへのアクセスも有効にしてください。';
	@override String get unknownStatus => 'システムの状態は不明です。音声取得の結果をご確認ください。';
	@override String get deny => '拒否';
	@override String get close => '閉じる';
	@override String get openSettings => 'マイクの設定';
	@override String get allow => '許可';
}

// Path: shortcuts
class _Translations$shortcuts$ja extends Translations$shortcuts$en {
	_Translations$shortcuts$ja._(TranslationsJa root) : this._root = root, super.internal(root);

	final TranslationsJa _root; // ignore: unused_field

	// Translations
	@override String get conflict => 'このキーは割り当て済みです。既存の設定を変更または削除してください。';
	@override String get unavailable => 'システムに登録できません。別のキーを選ぶか再試行してください。';
	@override String get unsupportedKey => 'Control または Alt と F1–F24 を使用してください（F12 を除く）。';
	@override String get unsupportedScope => 'このショートカット範囲は未対応です。';
	@override String get revision => '別のウィンドウで設定が更新されました。再読み込みしてください。';
	@override String get persistence => '保存できませんでした。以前の設定は保持されています。';
	@override String get forbidden => 'このページには管理権限がありません。';
	@override String get stale => 'ページが変更されました。再接続してください。';
	@override String get notReady => 'ページの準備が完了していません。';
	@override String get actionMissing => 'この操作は許可されていません。';
	@override String get backend => 'ショートカットサービスを利用できません。';
	@override String get invalid => '無効なショートカット要求です。';
	@override String get timeout => '処理がタイムアウトしました。再試行前に保存内容を確認してください。';
	@override String get closed => '接続が閉じられました。';
	@override String get cleanup => '登録の解除に失敗しました。設定変更前に再試行してください。';
}

/// The flat map containing all translations for locale <ja>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsJa {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'appTitle' => '同時通訳',
			'workspaceTitle' => '通訳ワークスペース',
			'sendEvent' => 'Flutter イベントを送信',
			'retry' => '再試行',
			'webError' => 'Web ページを読み込めませんでした',
			'unsupported' => 'このバージョンは Windows のみに対応しています',
			'startupError' => 'WebView2 の初期化に失敗しました。Microsoft Edge WebView2 Runtime がインストールされているか確認してください。',
			'closeConfirmation.title' => '同時通訳のウィンドウを閉じますか？',
			'closeConfirmation.description' => 'システムトレイに最小化すると、メインウィンドウのページとローカルサービスは実行を継続します。他のウィンドウには影響しません。アプリを終了すると、すべてのウィンドウを閉じ、ローカルサービスを停止します。',
			'closeConfirmation.skipForSession' => '今回の起動中は再確認しない',
			'closeConfirmation.skipForSessionHint' => 'メインウィンドウを閉じるときにシステムトレイに最小化する',
			'closeConfirmation.cancel' => 'キャンセル',
			'closeConfirmation.exit' => 'アプリを終了',
			'closeConfirmation.minimizeToTray' => 'トレイに最小化',
			'common.openLogs' => 'ログを表示',
			'common.languageToggle' => '中文 / English',
			'common.refreshPage' => '再読み込み',
			'common.goBack' => '戻る',
			'developer.title' => '同時通訳 · 開発用起動ページ',
			'developer.heading' => '開発モード',
			'developer.description' => 'ローカルの HTML ディレクトリを選択するか、Web URL を入力してアプリを開きます。',
			'developer.directory' => 'HTML ディレクトリ',
			'developer.directoryHint' => '空欄で内蔵デモを使用するか、ディレクトリの絶対パスを入力してください',
			'developer.starting' => '起動中…',
			'developer.start' => 'サービスを起動してアプリを開く',
			'developer.url' => 'Web URL',
			'developer.urlHint' => '例：http://localhost:5173 または https://example.com',
			'developer.invalidUrl' => '有効な HTTP/HTTPS の Web URL を入力してください（例：http://localhost:5173）',
			'developer.loadUrl' => 'Web ページを読み込む',
			'workspace.registerRuntime' => 'runtimeBridge を登録',
			'workspace.removeRuntime' => 'runtimeBridge を削除',
			'workspace.noJsCall' => 'JS はまだ呼び出されていません',
			'workspace.logsFailed' => ({required Object error}) => 'ログを開けませんでした：${error}',
			'workspace.sendFailed' => ({required Object error}) => 'メッセージを送信できませんでした：${error}',
			'workspace.messageSent' => 'Web ページにメッセージを送信しました',
			'workspace.sendMessage' => 'Flutter → JS メッセージ',
			'logs.title' => '同時通訳 · ログ',
			'logs.readFailed' => ({required Object error}) => 'ログを読み取れませんでした：${error}',
			'logs.resume' => '再開',
			'logs.pause' => '一時停止',
			'logs.clear' => '表示をクリア',
			'logs.search' => 'メッセージ、ソース、ウィンドウ ID を検索',
			'logs.allLevels' => 'すべてのレベル',
			'logs.summary' => ({required Object count}) => '${count} 件を表示 · 最大 1000 件をキャッシュ · 新しい順',
			'logs.empty' => '一致するログはありません',
			'logs.window' => 'ウィンドウ',
			'web.pageTitle' => '同時通訳 · ブリッジデモ',
			'web.heading' => 'Flutter ↔ Web ブリッジデモ',
			'web.bridgeWaiting' => 'ブリッジの準備を待っています…',
			'web.microphoneHeading' => 'マイクのハードウェア確認',
			'web.microphoneDescription' => 'マイクの音声トラックと入力レベルをローカルで確認します。音声の保存、アップロード、再生は行いません。話してレベルを確認してください。手動の確認は 30 秒後に自動停止します。',
			'web.microphoneStart' => '確認を開始',
			'web.microphoneStop' => '停止して解放',
			'web.microphoneVerify' => '自動検証（2 秒後に解放）',
			'web.microphoneIdle' => '未確認',
			'web.inputLevel' => '入力レベル',
			'web.microphonePrompt' => '確認を開始してマイクへのアクセスを要求します',
			'web.promiseHeading' => 'JS → Flutter：ネイティブ Promise と SDK',
			'web.promiseDescription' => '最初に interpreter.ready() を待ちます。ネイティブの callHandler は {ok, result/error} を返します。SDK の call は result を返し、失敗時は code を持つ Error をスローします。',
			'web.rawCall' => 'ネイティブ callHandler：ウィンドウ状態',
			'web.rawError' => 'ネイティブエラー：INVALID_REQUEST',
			'web.sdkError' => 'SDK エラー：METHOD_NOT_FOUND',
			'web.appInfo' => 'アプリ情報を取得',
			'web.ping' => 'Ping をテスト',
			'web.complex' => '中国語テキストとネストしたオブジェクト',
			'web.array' => '配列',
			'web.empty' => 'data を省略（既定値は {}）',
			'web.nullData' => '明示的な null（null を返す）',
			'web.handlersHeading' => '名前付き handler と動的登録',
			'web.handlersDescription' => '複数 handler の検証では windowBridge、logBridge、echoBridge（key: invoke）を呼び出し、logBridge からウィンドウのメソッドを呼べないことを確認します。動的 handler は Flutter ツールバーの拡張ボタンで登録してください。削除して再度呼び出すと失敗を確認できます。',
			'web.multiHandler' => '複数 handler を検証',
			'web.runtimeHandler' => 'runtimeBridge を呼び出す',
			'web.openLogs' => 'ログを表示',
			'web.writeLog' => 'JS ログを送信（null を返す）',
			'web.windowsHeading' => 'ネイティブウィンドウ',
			'web.newWindow' => 'ネイティブウィンドウを作成',
			'web.customWindow' => 'パラメーター付きウィンドウを作成',
			'web.windowContext' => '現在のウィンドウの作成パラメーターを取得',
			'web.pinWindow' => '現在のウィンドウを最前面に固定',
			'web.unpinWindow' => '最前面固定を解除',
			'web.restoreNormal' => '通常ウィンドウに戻す（位置とサイズのキャッシュを使用）',
			'web.pinDescription' => '固定ボタンは interpreterSetPinned を直接呼び出します。引数はブール値 1 つで、true は固定、false は解除です。',
			'web.width' => '幅',
			'web.height' => '高さ',
			'web.keep' => '維持',
			'web.automatic' => '自動／キャッシュ',
			'web.windowMode' => 'ウィンドウモード',
			'web.keepMode' => '現在のモードを維持',
			'web.floating' => 'floating（フローティングウィンドウ）',
			'web.normal' => 'normal（通常ウィンドウ）',
			'web.resizePolicy' => 'フローティング時のサイズ変更設定',
			'web.keepResize' => '現在の設定を維持（フローティング開始時は既定で無効）',
			'web.allowResize' => 'サイズ変更を許可',
			'web.disableResize' => 'サイズ変更を禁止',
			'web.resize' => 'ウィンドウサイズを変更',
			'web.sizeDescription' => 'interpreterSetWindowSize の全フィールドは省略可能です。幅と高さは Web ビューポートの論理ピクセル（innerWidth/innerHeight）で、Flutter ツールバーとステータス領域を含みません。X/Y はウィンドウ外枠の左上の物理スクリーン座標です。初回のフローティング位置は右上から 24 論理ピクセルの余白を取ります。通常モードに戻る際は、キャッシュした位置とサイズを復元してから指定位置を適用します。',
			'web.modeDescription' => '空欄のフィールドは送信しません。normal への切り替え時は位置、サイズ、操作機能を復元し、指定した幅と高さを適用します。floating は既定で最前面固定、ドラッグ可能、サイズ変更不可です。サイズ変更の許可は最前面固定とは独立して、端からのサイズ変更を有効にします。',
			'web.normalDescription' => 'normal は常にサイズ変更を許可し、タイトルバー、システムメニュー、最大化・最小化・閉じる操作を復元します。resizable: false は floating モードでのみ有効です。',
			'web.windowState' => 'SDK：ウィンドウ状態',
			'web.windowTest' => 'ウィンドウ機能を検証',
			'web.windowTestDescription' => '検証では現在の最前面固定を切り替えて元に戻し、中国語のパラメーター付き子ウィンドウを作成します。子ウィンドウで作成パラメーターを取得し、終了後に手動で閉じてください。',
			'web.languageHeading' => 'アプリの言語',
			'web.languageDescription' => 'changeLang は言語配列の最初の項目（例：[\'en\']）でアプリの言語を切り替えます。既定では端末の言語に従い、system でこの設定に戻せます。中国語と英語に対応し、フォールバックは英語です。',
			'web.chinese' => '中文',
			'web.systemLanguage' => '端末の言語に従う',
			'web.results' => '呼び出し結果',
			'web.waiting' => '呼び出し待ち…',
			'web.messagesHeading' => 'Flutter → JS：receiveFlutter',
			'web.messagesDescription' => 'Flutter ツールバーのメッセージまたはカウンターボタンをクリックすると {key, data} を表示します。key に応じて native.message / native.counter を処理します。送信はスクリプトの実行のみを確認し、Web 側の処理の応答は待ちません。',
			'web.listen' => '受信を開始',
			'web.unlisten' => '受信を停止',
			'web.counter' => 'ネイティブカウント：',
			'web.noMessages' => 'Flutter メッセージはまだありません',
			'web.listening' => 'receiveFlutter を受信中',
			'web.notListening' => '受信を停止しました。「受信を開始」で再開できます',
			'web.parameterWindow' => '同時通訳 · パラメーターウィンドウ',
			'web.testWindow' => '同時通訳 · ウィンドウ検証',
			'web.runtimeHint' => '最初に Flutter ツールバーの拡張ボタンで runtimeBridge を登録してください。削除して再度呼び出すと失敗を確認できます。',
			'web.bridgeReady' => 'ブリッジの準備ができました',
			'web.bridgeUnavailable' => 'ブリッジを利用できません。Flutter ワークスペースでこのページを開いてください。',
			'web.userStopped' => 'ユーザーが停止しました',
			'web.microphonePassed' => '確認に成功し、マイクを解放しました',
			'web.microphoneStopped' => '確認を停止しました',
			'web.microphoneRequesting' => 'マイクへのアクセスを要求中…',
			'web.insecureContext' => 'アプリのローカルデモまたは有効な HTTPS ページを開いてください',
			'web.permissionTimeout' => '権限の要求がタイムアウトしました。停止して再試行してください。',
			'web.deviceDisconnected' => 'デバイスが切断されました',
			'web.microphoneActive' => 'マイクを開きました。話してレベルを確認してください',
			'web.verificationComplete' => '自動検証が完了しました',
			'web.checkComplete' => '30 秒間の確認が完了しました',
			'web.levelUnavailable' => '音声トラックを開きました。この環境ではレベルを表示できません',
			'web.permissionDenied' => 'Windows のマイクとデスクトップアプリのアクセス設定、サイトの権限、iframe ポリシーを確認してください',
			'web.deviceMissing' => 'マイクが見つかりません。デバイスを接続して再試行してください。',
			'web.deviceUnreadable' => 'デバイスを読み取れません。ドライバーや他のアプリで使用中でないか確認してください。',
			'web.microphoneFailed' => '確認に失敗しました',
			'web.pageHidden' => 'ページが非表示になりました',
			'web.shortcutHeading' => 'Shortcut settings · Debug',
			'web.shortcutDescription' => 'Use simulated settings tests or real system hotkeys. Native bindings are saved independently and restored when this Debug demo starts again. Actions toggle demo state only; no translation service is started.',
			'web.shortcutMode' => 'Test mode',
			'web.shortcutSimulated' => 'Simulated · no system registration',
			'web.shortcutNative' => 'Native · global hotkeys',
			'web.shortcutConnect' => 'Connect native backend',
			'web.shortcutAction' => 'Demo action',
			'web.shortcutInterpretation' => 'Toggle demo interpretation',
			'web.shortcutSubtitle' => 'Toggle demo subtitles',
			'web.shortcutKey' => 'Function key',
			'web.shortcutRecord' => 'Record shortcut',
			'web.shortcutRecordHint' => 'Click Record, then press Ctrl/Alt + F-key; Esc cancels',
			'web.shortcutCheck' => 'Check conflicts',
			'web.shortcutSave' => 'Save / update selected action',
			'web.shortcutEnable' => 'Enable / disable selected action',
			'web.shortcutDelete' => 'Delete selected binding',
			'web.shortcutRetry' => 'Retry registration',
			'web.shortcutRefresh' => 'Read bindings / results',
			'web.shortcutSimulationTests' => 'Simulated failure and restore tests',
			'web.shortcutSimulationHint' => 'Simulation is isolated from system hotkeys and native settings. Restore recreates a service from an in-memory snapshot; refreshing this page clears simulated settings.',
			'web.shortcutFailure' => 'Next simulated save failure',
			'web.shortcutFailureOccupied' => 'System combination unavailable',
			'web.shortcutFailureStore' => 'Settings write failed',
			'web.shortcutInject' => 'Inject failure',
			'web.shortcutRestore' => 'Simulate service restart',
			'web.shortcutSimFire' => 'Simulate selected action',
			'web.shortcutVerify' => 'Run isolated simulated suite',
			'web.shortcutNativeTests' => 'Native tests: focus, background and persistence',
			'web.shortcutNativeStep1' => 'Choose Native mode and save a binding. Assign the same key to the other action to check the conflict message. A disabled binding keeps its key reservation; delete or change it to release that reservation.',
			'web.shortcutNativeStep2' => 'Press the saved key with the WebView focused, then while another app is focused, then minimized or hidden to the tray. Each accepted action must update the native counter without restoring the window.',
			'web.shortcutNativeStep3' => 'Refresh this page, then exit and restart the Debug app. Open the built-in demo and press the saved key without saving again.',
			'web.shortcutNativeStep4' => 'Read results after 1, 5 and 30 minutes in the background. Compare fired/complete records and focus state. Disabled/deleted bindings must stop responding; delete test bindings when finished.',
			'web.shortcutBindings' => 'Bindings and native execution history',
			'web.shortcutResults' => 'Test result',
			'web.shortcutEvents' => 'Web action counters and events',
			'web.shortcutNativeHint' => 'Real system registration in the Debug main window. Saved bindings stay active in simulation mode too; disable or delete them explicitly to release them.',
			'web.shortcutConflict' => 'This combination is already configured for another action. View saved bindings and change or delete the existing binding; this change was not saved.',
			'web.shortcutOccupied' => 'System registration failed: the combination may be reserved or used by another app. Choose another key or retry after releasing it. Existing settings are retained.',
			'web.shortcutSaveFailed' => 'Settings could not be saved. The previous binding is retained; inspect the results for cleanup errors.',
			'web.shortcutRevision' => 'Settings changed. Read the latest bindings and save again.',
			'web.shortcutInvalidKey' => 'Use Ctrl and/or Alt with F1–F24, excluding F12. Win/Meta and modifier-only bindings are unsupported.',
			'web.shortcutNotReady' => 'The web page is not ready. Reconnect after it finishes loading.',
			'web.shortcutPrecheck' => 'No configured conflict found. System availability is checked only when saving.',
			'web.shortcutSaved' => 'Native binding saved. Check registration and delivery status below.',
			'web.shortcutSimSaved' => 'Simulated binding saved; no system registration was made.',
			'web.shortcutSelectSaved' => 'Save the selected demo action first.',
			'web.shortcutNativeUnavailable' => 'Native tests require the built-in assets demo in the Debug main window. Simulation remains available; read backend results if initialization failed.',
			'web.webShortcutHeading' => 'Web-driven shortcuts · Debug',
			'web.webShortcutDescription' => 'The Web sends the complete configuration on startup and after edits. The app binds keys and returns the matching action. Input focus pauses registration.',
			'web.webShortcutConfig' => 'Configuration (enabled, bindings)',
			'web.webShortcutApply' => 'Apply configuration',
			'web.webShortcutPause' => 'Pause / resume',
			'web.webShortcutHint' => 'Initially disabled. Set enabled to true and apply to test F20; action names and keys are editable. Changes replace all bindings for this page.',
			'web.webShortcutEvents' => 'Actions received from the app',
			'web.webShortcutLegacy' => 'The section below exercises the separate persistent shortcut API.',
			'native.showMain' => 'メインウィンドウを表示',
			'native.exit' => 'アプリを終了',
			'native.secondaryTitle' => '同時通訳 · サブウィンドウ',
			'microphonePermission.title' => 'マイクの使用許可',
			'microphonePermission.blockedTitle' => 'マイクへのアクセス制限',
			'microphonePermission.request' => ({required Object origin}) => '${origin}\n音声取得のためマイクの使用を求めています。',
			'microphonePermission.blockedDescription' => 'Windows のプライバシー設定でマイクとデスクトップアプリのアクセスを有効にし、再試行してください。',
			'microphonePermission.description' => '許可はアプリの再起動後も保持されます。Windows のマイクへのアクセスも有効にしてください。',
			'microphonePermission.unknownStatus' => 'システムの状態は不明です。音声取得の結果をご確認ください。',
			'microphonePermission.deny' => '拒否',
			'microphonePermission.close' => '閉じる',
			'microphonePermission.openSettings' => 'マイクの設定',
			'microphonePermission.allow' => '許可',
			'shortcuts.conflict' => 'このキーは割り当て済みです。既存の設定を変更または削除してください。',
			'shortcuts.unavailable' => 'システムに登録できません。別のキーを選ぶか再試行してください。',
			'shortcuts.unsupportedKey' => 'Control または Alt と F1–F24 を使用してください（F12 を除く）。',
			'shortcuts.unsupportedScope' => 'このショートカット範囲は未対応です。',
			'shortcuts.revision' => '別のウィンドウで設定が更新されました。再読み込みしてください。',
			'shortcuts.persistence' => '保存できませんでした。以前の設定は保持されています。',
			'shortcuts.forbidden' => 'このページには管理権限がありません。',
			'shortcuts.stale' => 'ページが変更されました。再接続してください。',
			'shortcuts.notReady' => 'ページの準備が完了していません。',
			'shortcuts.actionMissing' => 'この操作は許可されていません。',
			'shortcuts.backend' => 'ショートカットサービスを利用できません。',
			'shortcuts.invalid' => '無効なショートカット要求です。',
			'shortcuts.timeout' => '処理がタイムアウトしました。再試行前に保存内容を確認してください。',
			'shortcuts.closed' => '接続が閉じられました。',
			'shortcuts.cleanup' => '登録の解除に失敗しました。設定変更前に再試行してください。',
			_ => null,
		};
	}
}
