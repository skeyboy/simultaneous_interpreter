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
class TranslationsZhTw extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsZhTw({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.zhTw,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <zh-TW>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsZhTw _root = this; // ignore: unused_field

	@override 
	TranslationsZhTw $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsZhTw(meta: meta ?? this.$meta);

	// Translations
	@override String get appTitle => '譯員同傳';
	@override String get workspaceTitle => '同傳工作區';
	@override String get sendEvent => '傳送 Flutter 事件';
	@override String get retry => '重試';
	@override String get webError => '網頁載入失敗';
	@override String get unsupported => '此版本僅支援 Windows';
	@override String get startupError => 'WebView2 初始化失敗，請確認已安裝 Microsoft Edge WebView2 Runtime。';
	@override late final Translations$closeConfirmation$zh_TW closeConfirmation = Translations$closeConfirmation$zh_TW.internal(_root);
	@override late final Translations$common$zh_TW common = Translations$common$zh_TW.internal(_root);
	@override late final Translations$developer$zh_TW developer = Translations$developer$zh_TW.internal(_root);
	@override late final Translations$workspace$zh_TW workspace = Translations$workspace$zh_TW.internal(_root);
	@override late final Translations$logs$zh_TW logs = Translations$logs$zh_TW.internal(_root);
	@override late final Translations$web$zh_TW web = Translations$web$zh_TW.internal(_root);
	@override late final Translations$native$zh_TW native = Translations$native$zh_TW.internal(_root);
	@override late final Translations$microphonePermission$zh_TW microphonePermission = Translations$microphonePermission$zh_TW.internal(_root);
	@override late final Translations$shortcuts$zh_TW shortcuts = Translations$shortcuts$zh_TW.internal(_root);
}

// Path: closeConfirmation
class Translations$closeConfirmation$zh_TW extends Translations$closeConfirmation$en {
	Translations$closeConfirmation$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '關閉譯員同傳視窗？';
	@override String get description => '最小化至系統匣後，主視窗的網頁和本機服務會繼續執行，其他視窗不受影響。結束應用程式將關閉所有視窗並停止本機服務。';
	@override String get skipForSession => '本次執行期間不再詢問';
	@override String get skipForSessionHint => '關閉主視窗時最小化至系統匣';
	@override String get cancel => '取消';
	@override String get exit => '結束應用程式';
	@override String get minimizeToTray => '最小化至系統匣';
}

// Path: common
class Translations$common$zh_TW extends Translations$common$en {
	Translations$common$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get openLogs => '檢視記錄';
	@override String get languageToggle => '中文 / English';
	@override String get refreshPage => '重新整理';
	@override String get goBack => '返回';
}

// Path: developer
class Translations$developer$zh_TW extends Translations$developer$en {
	Translations$developer$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '譯員同傳 · 開發啟動頁';
	@override String get heading => '開發模式';
	@override String get description => '選擇本機 HTML 目錄，或輸入網頁 URL 開啟應用程式。';
	@override String get directory => 'HTML 目錄';
	@override String get directoryHint => '留空使用內建示範，或輸入絕對目錄路徑';
	@override String get starting => '正在啟動…';
	@override String get start => '啟動服務並開啟應用程式';
	@override String get url => '網頁 URL';
	@override String get urlHint => '例如 http://localhost:5173 或 https://example.com';
	@override String get invalidUrl => '請輸入有效的 HTTP/HTTPS 網頁 URL，例如 http://localhost:5173';
	@override String get loadUrl => '載入網頁';
}

// Path: workspace
class Translations$workspace$zh_TW extends Translations$workspace$en {
	Translations$workspace$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get registerRuntime => '註冊 runtimeBridge';
	@override String get removeRuntime => '移除 runtimeBridge';
	@override String get noJsCall => '尚未呼叫 JS';
	@override String logsFailed({required Object error}) => '開啟記錄失敗：${error}';
	@override String sendFailed({required Object error}) => '傳送訊息失敗：${error}';
	@override String get messageSent => '已傳送訊息至網頁';
	@override String get sendMessage => 'Flutter → JS 訊息';
}

// Path: logs
class Translations$logs$zh_TW extends Translations$logs$en {
	Translations$logs$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '譯員同傳 · 記錄';
	@override String readFailed({required Object error}) => '讀取記錄失敗：${error}';
	@override String get resume => '繼續';
	@override String get pause => '暫停';
	@override String get clear => '清除顯示內容';
	@override String get search => '搜尋訊息、來源或視窗 ID';
	@override String get allLevels => '所有層級';
	@override String summary({required Object count}) => '顯示 ${count} 筆 · 最多快取 1000 筆 · 最新在前';
	@override String get empty => '沒有符合條件的記錄';
	@override String get window => '視窗';
}

// Path: web
class Translations$web$zh_TW extends Translations$web$en {
	Translations$web$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get pageTitle => '譯員同傳 · 橋接示範';
	@override String get heading => 'Flutter ↔ Web 橋接示範';
	@override String get bridgeWaiting => '等待橋接就緒…';
	@override String get microphoneHeading => '麥克風硬體檢測';
	@override String get microphoneDescription => '僅在本機檢測麥克風音軌和輸入音量，不儲存、不上傳、不播放音訊。請說話觀察音量；手動檢測會在 30 秒後自動停止。';
	@override String get microphoneStart => '開始檢測';
	@override String get microphoneStop => '停止並釋放';
	@override String get microphoneVerify => '自動驗證（2 秒後釋放）';
	@override String get microphoneIdle => '尚未檢測';
	@override String get inputLevel => '輸入音量';
	@override String get microphonePrompt => '開始檢測以要求麥克風存取權限';
	@override String get promiseHeading => 'JS → Flutter：原生 Promise 與 SDK';
	@override String get promiseDescription => '請先等待 interpreter.ready()。原生 callHandler 傳回 {ok, result/error}；SDK call 傳回 result，失敗時擲回含有 code 的 Error。';
	@override String get rawCall => '原生 callHandler：視窗狀態';
	@override String get rawError => '原生錯誤：INVALID_REQUEST';
	@override String get sdkError => 'SDK 錯誤：METHOD_NOT_FOUND';
	@override String get appInfo => '取得應用程式資訊';
	@override String get ping => '測試 Ping';
	@override String get complex => '中文與巢狀物件';
	@override String get array => '陣列';
	@override String get empty => '省略 data（預設為 {}）';
	@override String get nullData => '明確傳入 null（傳回 null）';
	@override String get handlersHeading => '具名 handler 與動態註冊';
	@override String get handlersDescription => '多 handler 驗證會分別呼叫 windowBridge、logBridge 和 echoBridge（key: invoke），並確認 logBridge 無法呼叫視窗方法。動態 handler 需先透過 Flutter 工具列的擴充按鈕註冊；移除後再次呼叫即可觀察失敗結果。';
	@override String get multiHandler => '驗證多個 handler';
	@override String get runtimeHandler => '呼叫 runtimeBridge';
	@override String get openLogs => '檢視記錄';
	@override String get writeLog => '傳送 JS 記錄（傳回 null）';
	@override String get windowsHeading => '原生視窗';
	@override String get newWindow => '建立原生視窗';
	@override String get customWindow => '建立含參數的視窗';
	@override String get windowContext => '讀取目前視窗的建立參數';
	@override String get pinWindow => '將目前視窗置頂';
	@override String get unpinWindow => '取消置頂';
	@override String get restoreNormal => '還原一般視窗（使用快取位置與尺寸）';
	@override String get pinDescription => '置頂按鈕直接呼叫 interpreterSetPinned，唯一參數為布林值：true 置頂，false 取消置頂。';
	@override String get width => '寬度';
	@override String get height => '高度';
	@override String get keep => '保留';
	@override String get automatic => '自動／快取';
	@override String get windowMode => '視窗模式';
	@override String get keepMode => '保留目前模式';
	@override String get floating => 'floating（浮動視窗）';
	@override String get normal => 'normal（一般視窗）';
	@override String get resizePolicy => '浮動視窗縮放設定';
	@override String get keepResize => '保留目前設定（進入浮動模式時預設停用）';
	@override String get allowResize => '允許調整大小';
	@override String get disableResize => '禁止調整大小';
	@override String get resize => '調整視窗大小';
	@override String get sizeDescription => 'interpreterSetWindowSize 的所有欄位皆為選填。寬高為網頁檢視區的邏輯像素（innerWidth/innerHeight），不含 Flutter 工具列與狀態區。X/Y 為視窗外框左上角的螢幕實體像素座標。首次進入浮動模式時，右上角預留 24 邏輯像素邊距。返回一般模式時先還原快取的位置與尺寸，再套用指定位置。';
	@override String get modeDescription => '空白欄位不會傳送。切換至 normal 時，先還原位置、尺寸與操作功能，再套用輸入的寬高。floating 預設置頂、可拖曳且不可調整大小。允許縮放可啟用邊緣縮放，與置頂設定互相獨立。';
	@override String get normalDescription => 'normal 一律允許調整大小，並還原標題列、系統選單及最大化／最小化／關閉功能。resizable: false 僅適用於 floating 模式。';
	@override String get windowState => 'SDK：視窗狀態';
	@override String get windowTest => '驗證視窗功能';
	@override String get windowTestDescription => '驗證會切換並還原目前的置頂狀態，再建立含中文參數的子視窗。請在子視窗讀取建立參數，完成後手動關閉。';
	@override String get languageHeading => '應用程式語言';
	@override String get languageDescription => 'changeLang 使用語言陣列的第一項（例如 [\'en\']）切換應用程式語言。預設跟隨裝置；system 可還原此設定。目前支援中文和英文，並以英文作為後備語言。';
	@override String get chinese => '中文';
	@override String get systemLanguage => '跟隨裝置語言';
	@override String get results => '呼叫結果';
	@override String get waiting => '等待呼叫…';
	@override String get messagesHeading => 'Flutter → JS：receiveFlutter';
	@override String get messagesDescription => '點選 Flutter 工具列的訊息或計數按鈕以檢視 {key, data}。依 key 處理 native.message / native.counter。傳送僅確認指令碼執行，不會等待網頁業務回覆。';
	@override String get listen => '開始監聽';
	@override String get unlisten => '停止監聽';
	@override String get counter => '原生計數：';
	@override String get noMessages => '尚未收到 Flutter 訊息';
	@override String get listening => '正在監聽 receiveFlutter';
	@override String get notListening => '已停止監聽；點選開始監聽即可恢復';
	@override String get parameterWindow => '譯員同傳 · 參數視窗';
	@override String get testWindow => '譯員同傳 · 視窗驗證';
	@override String get runtimeHint => '請先透過 Flutter 工具列的擴充按鈕註冊 runtimeBridge；移除後再次呼叫即可觀察失敗結果。';
	@override String get bridgeReady => '橋接已就緒';
	@override String get bridgeUnavailable => '橋接無法使用，請在 Flutter 工作區中開啟此網頁。';
	@override String get userStopped => '使用者已停止';
	@override String get microphonePassed => '檢測通過，麥克風已釋放';
	@override String get microphoneStopped => '檢測已停止';
	@override String get microphoneRequesting => '正在要求麥克風存取權限…';
	@override String get insecureContext => '請透過應用程式的本機示範或有效的 HTTPS 網頁開啟';
	@override String get permissionTimeout => '等待授權逾時，請停止後重試。';
	@override String get deviceDisconnected => '裝置已中斷連線';
	@override String get microphoneActive => '麥克風已開啟，請說話觀察音量';
	@override String get verificationComplete => '自動驗證完成';
	@override String get checkComplete => '30 秒檢測完成';
	@override String get levelUnavailable => '音軌已開啟；此環境不支援音量顯示';
	@override String get permissionDenied => '請檢查 Windows 麥克風與桌面應用程式存取設定、網站權限及 iframe 原則';
	@override String get deviceMissing => '找不到麥克風，請連接裝置後重試。';
	@override String get deviceUnreadable => '無法讀取裝置，請檢查驅動程式或其他應用程式是否正在使用。';
	@override String get microphoneFailed => '檢測失敗';
	@override String get pageHidden => '網頁已隱藏';
	@override String get shortcutHeading => '快捷键设置 · Debug';
	@override String get shortcutDescription => '可选择模拟设置测试或真实系统全局快捷键。真实绑定独立保存，下次启动此 Debug demo 时恢复。动作仅切换演示状态，不启动实际同传服务。';
	@override String get shortcutMode => '测试模式';
	@override String get shortcutSimulated => '模拟模式 · 不注册系统热键';
	@override String get shortcutNative => '真实模式 · 系统全局快捷键';
	@override String get shortcutConnect => '连接真实后端';
	@override String get shortcutAction => '测试动作';
	@override String get shortcutInterpretation => '切换演示同传状态';
	@override String get shortcutSubtitle => '切换演示字幕状态';
	@override String get shortcutKey => '功能键';
	@override String get shortcutRecord => '开始录制';
	@override String get shortcutRecordHint => '点击录制后按 Ctrl/Alt + 功能键；Esc 取消';
	@override String get shortcutCheck => '检查冲突';
	@override String get shortcutSave => '保存 / 更新所选动作';
	@override String get shortcutEnable => '启用 / 停用所选动作';
	@override String get shortcutDelete => '删除所选绑定';
	@override String get shortcutRetry => '重试注册';
	@override String get shortcutRefresh => '读取绑定 / 执行结果';
	@override String get shortcutSimulationTests => '模拟：故障注入与恢复测试';
	@override String get shortcutSimulationHint => '模拟状态与系统热键、真实配置完全隔离。模拟重启从内存快照恢复；刷新页面会清空模拟配置。';
	@override String get shortcutFailure => '下一次模拟保存失败';
	@override String get shortcutFailureOccupied => '系统组合键不可用';
	@override String get shortcutFailureStore => '配置保存失败';
	@override String get shortcutInject => '注入失败';
	@override String get shortcutRestore => '模拟服务重启';
	@override String get shortcutSimFire => '模拟触发所选动作';
	@override String get shortcutVerify => '运行隔离模拟测试集';
	@override String get shortcutNativeTests => '真实测试：焦点、后台与持久化';
	@override String get shortcutNativeStep1 => '切换真实模式并保存绑定。将相同组合键分配给另一个动作，检查冲突提示。停用仍保留配置占位，删除或改键后才释放占位。';
	@override String get shortcutNativeStep2 => '分别在 WebView 获得焦点、其他应用获得焦点、窗口最小化及隐藏到托盘时按键。每次被接受的操作都应增加真实计数，且不唤回窗口。';
	@override String get shortcutNativeStep3 => '刷新页面，再完全退出并重启 Debug 应用。打开内置 demo，不再次保存，直接按已保存的快捷键验证恢复。';
	@override String get shortcutNativeStep4 => '后台运行 1、5、30 分钟后读取结果，对照 fired/complete 记录与焦点状态。停用、删除后不应响应；测试结束请删除真实测试绑定。';
	@override String get shortcutBindings => '绑定与原生执行历史';
	@override String get shortcutResults => '测试结果';
	@override String get shortcutEvents => 'Web 动作计数与事件';
	@override String get shortcutNativeHint => 'Debug 主窗口真实注册系统热键。切到模拟模式后，已保存的真实绑定仍然有效；请明确停用或删除以释放。';
	@override String get shortcutConflict => '该组合键已分配给其他动作。请查看已有绑定，修改或删除后重试；本次设置未保存。';
	@override String get shortcutOccupied => '系统注册失败，组合键可能被系统保留或其他程序占用。请更换组合键，或释放占用后重试；原配置保留。';
	@override String get shortcutSaveFailed => '配置未能保存，保留原绑定；请查看结果中的清理错误。';
	@override String get shortcutRevision => '配置已被更新，请读取最新绑定后重新保存。';
	@override String get shortcutInvalidKey => '请使用 Ctrl 和/或 Alt + F1–F24（不含 F12）；暂不支持 Win/Meta 或纯修饰键。';
	@override String get shortcutNotReady => '网页尚未就绪，请加载完成后重新连接。';
	@override String get shortcutPrecheck => '未发现已配置的冲突；保存时才检查系统是否可注册。';
	@override String get shortcutSaved => '真实绑定已保存，请检查下方注册与投递状态。';
	@override String get shortcutSimSaved => '模拟绑定已保存，未注册系统热键。';
	@override String get shortcutSelectSaved => '请先保存所选测试动作。';
	@override String get shortcutNativeUnavailable => '真实测试需在 Debug 主窗口的内置 assets demo 中运行。模拟测试仍可使用；初始化失败时请查看后端结果。';
	@override String get webShortcutHeading => 'Web 配置驱动快捷键 · Debug';
	@override String get webShortcutDescription => 'Web 在启动和修改设置后发送完整配置；App 绑定并监听按键，命中后回传 action。输入期间暂停绑定。';
	@override String get webShortcutConfig => '配置（enabled、bindings）';
	@override String get webShortcutApply => '应用配置';
	@override String get webShortcutPause => '暂停 / 恢复';
	@override String get webShortcutHint => '初始停用。将 enabled 改为 true 并应用后可测试 F20；动作名和按键均可修改。每次替换本页面全部绑定。';
	@override String get webShortcutEvents => '收到的 App 动作';
	@override String get webShortcutLegacy => '下方为独立的持久化快捷键 API 测试区。';
}

// Path: native
class Translations$native$zh_TW extends Translations$native$en {
	Translations$native$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get showMain => '顯示主視窗';
	@override String get exit => '結束應用程式';
	@override String get secondaryTitle => '譯員同傳 · 子視窗';
}

// Path: microphonePermission
class Translations$microphonePermission$zh_TW extends Translations$microphonePermission$en {
	Translations$microphonePermission$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get title => '麥克風授權';
	@override String get blockedTitle => '麥克風存取受限';
	@override String request({required Object origin}) => '${origin}\n請求使用麥克風擷取語音。';
	@override String get blockedDescription => '請在 Windows 隱私權設定中開啟麥克風及桌面應用程式存取，然後重試。';
	@override String get description => '授權將保留，重新啟動後無需再次確認。\n仍須開啟 Windows 麥克風存取。';
	@override String get unknownStatus => '系統狀態未知，請以實際擷取結果為準。';
	@override String get deny => '拒絕';
	@override String get close => '關閉';
	@override String get openSettings => '系統麥克風設定';
	@override String get allow => '允許';
}

// Path: shortcuts
class Translations$shortcuts$zh_TW extends Translations$shortcuts$en {
	Translations$shortcuts$zh_TW.internal(TranslationsZhTw root) : this._root = root, super.internal(root);

	final TranslationsZhTw _root; // ignore: unused_field

	// Translations
	@override String get conflict => '此組合鍵已分配，請修改或刪除現有綁定。';
	@override String get unavailable => '系統無法註冊此組合鍵，請更換組合鍵或釋放佔用後重試。';
	@override String get unsupportedKey => '請使用 Control 或 Alt + F1–F24（不含 F12）。';
	@override String get unsupportedScope => '不支援此快捷鍵範圍。';
	@override String get revision => '設定已被其他視窗更新，請重新整理後儲存。';
	@override String get persistence => '設定儲存失敗，已保留原設定。';
	@override String get forbidden => '目前頁面無權管理這些快捷鍵。';
	@override String get stale => '頁面已變更，請重新連線。';
	@override String get notReady => '網頁尚未就緒。';
	@override String get actionMissing => '此動作未獲應用程式授權。';
	@override String get backend => '快捷鍵服務無法使用。';
	@override String get invalid => '快捷鍵請求無效。';
	@override String get timeout => '快捷鍵操作逾時，重試前請先確認已儲存的設定。';
	@override String get closed => '快捷鍵連線已關閉。';
	@override String get cleanup => '註冊清理失敗，請先重試再修改設定。';
}

/// The flat map containing all translations for locale <zh-TW>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsZhTw {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'appTitle' => '譯員同傳',
			'workspaceTitle' => '同傳工作區',
			'sendEvent' => '傳送 Flutter 事件',
			'retry' => '重試',
			'webError' => '網頁載入失敗',
			'unsupported' => '此版本僅支援 Windows',
			'startupError' => 'WebView2 初始化失敗，請確認已安裝 Microsoft Edge WebView2 Runtime。',
			'closeConfirmation.title' => '關閉譯員同傳視窗？',
			'closeConfirmation.description' => '最小化至系統匣後，主視窗的網頁和本機服務會繼續執行，其他視窗不受影響。結束應用程式將關閉所有視窗並停止本機服務。',
			'closeConfirmation.skipForSession' => '本次執行期間不再詢問',
			'closeConfirmation.skipForSessionHint' => '關閉主視窗時最小化至系統匣',
			'closeConfirmation.cancel' => '取消',
			'closeConfirmation.exit' => '結束應用程式',
			'closeConfirmation.minimizeToTray' => '最小化至系統匣',
			'common.openLogs' => '檢視記錄',
			'common.languageToggle' => '中文 / English',
			'common.refreshPage' => '重新整理',
			'common.goBack' => '返回',
			'developer.title' => '譯員同傳 · 開發啟動頁',
			'developer.heading' => '開發模式',
			'developer.description' => '選擇本機 HTML 目錄，或輸入網頁 URL 開啟應用程式。',
			'developer.directory' => 'HTML 目錄',
			'developer.directoryHint' => '留空使用內建示範，或輸入絕對目錄路徑',
			'developer.starting' => '正在啟動…',
			'developer.start' => '啟動服務並開啟應用程式',
			'developer.url' => '網頁 URL',
			'developer.urlHint' => '例如 http://localhost:5173 或 https://example.com',
			'developer.invalidUrl' => '請輸入有效的 HTTP/HTTPS 網頁 URL，例如 http://localhost:5173',
			'developer.loadUrl' => '載入網頁',
			'workspace.registerRuntime' => '註冊 runtimeBridge',
			'workspace.removeRuntime' => '移除 runtimeBridge',
			'workspace.noJsCall' => '尚未呼叫 JS',
			'workspace.logsFailed' => ({required Object error}) => '開啟記錄失敗：${error}',
			'workspace.sendFailed' => ({required Object error}) => '傳送訊息失敗：${error}',
			'workspace.messageSent' => '已傳送訊息至網頁',
			'workspace.sendMessage' => 'Flutter → JS 訊息',
			'logs.title' => '譯員同傳 · 記錄',
			'logs.readFailed' => ({required Object error}) => '讀取記錄失敗：${error}',
			'logs.resume' => '繼續',
			'logs.pause' => '暫停',
			'logs.clear' => '清除顯示內容',
			'logs.search' => '搜尋訊息、來源或視窗 ID',
			'logs.allLevels' => '所有層級',
			'logs.summary' => ({required Object count}) => '顯示 ${count} 筆 · 最多快取 1000 筆 · 最新在前',
			'logs.empty' => '沒有符合條件的記錄',
			'logs.window' => '視窗',
			'web.pageTitle' => '譯員同傳 · 橋接示範',
			'web.heading' => 'Flutter ↔ Web 橋接示範',
			'web.bridgeWaiting' => '等待橋接就緒…',
			'web.microphoneHeading' => '麥克風硬體檢測',
			'web.microphoneDescription' => '僅在本機檢測麥克風音軌和輸入音量，不儲存、不上傳、不播放音訊。請說話觀察音量；手動檢測會在 30 秒後自動停止。',
			'web.microphoneStart' => '開始檢測',
			'web.microphoneStop' => '停止並釋放',
			'web.microphoneVerify' => '自動驗證（2 秒後釋放）',
			'web.microphoneIdle' => '尚未檢測',
			'web.inputLevel' => '輸入音量',
			'web.microphonePrompt' => '開始檢測以要求麥克風存取權限',
			'web.promiseHeading' => 'JS → Flutter：原生 Promise 與 SDK',
			'web.promiseDescription' => '請先等待 interpreter.ready()。原生 callHandler 傳回 {ok, result/error}；SDK call 傳回 result，失敗時擲回含有 code 的 Error。',
			'web.rawCall' => '原生 callHandler：視窗狀態',
			'web.rawError' => '原生錯誤：INVALID_REQUEST',
			'web.sdkError' => 'SDK 錯誤：METHOD_NOT_FOUND',
			'web.appInfo' => '取得應用程式資訊',
			'web.ping' => '測試 Ping',
			'web.complex' => '中文與巢狀物件',
			'web.array' => '陣列',
			'web.empty' => '省略 data（預設為 {}）',
			'web.nullData' => '明確傳入 null（傳回 null）',
			'web.handlersHeading' => '具名 handler 與動態註冊',
			'web.handlersDescription' => '多 handler 驗證會分別呼叫 windowBridge、logBridge 和 echoBridge（key: invoke），並確認 logBridge 無法呼叫視窗方法。動態 handler 需先透過 Flutter 工具列的擴充按鈕註冊；移除後再次呼叫即可觀察失敗結果。',
			'web.multiHandler' => '驗證多個 handler',
			'web.runtimeHandler' => '呼叫 runtimeBridge',
			'web.openLogs' => '檢視記錄',
			'web.writeLog' => '傳送 JS 記錄（傳回 null）',
			'web.windowsHeading' => '原生視窗',
			'web.newWindow' => '建立原生視窗',
			'web.customWindow' => '建立含參數的視窗',
			'web.windowContext' => '讀取目前視窗的建立參數',
			'web.pinWindow' => '將目前視窗置頂',
			'web.unpinWindow' => '取消置頂',
			'web.restoreNormal' => '還原一般視窗（使用快取位置與尺寸）',
			'web.pinDescription' => '置頂按鈕直接呼叫 interpreterSetPinned，唯一參數為布林值：true 置頂，false 取消置頂。',
			'web.width' => '寬度',
			'web.height' => '高度',
			'web.keep' => '保留',
			'web.automatic' => '自動／快取',
			'web.windowMode' => '視窗模式',
			'web.keepMode' => '保留目前模式',
			'web.floating' => 'floating（浮動視窗）',
			'web.normal' => 'normal（一般視窗）',
			'web.resizePolicy' => '浮動視窗縮放設定',
			'web.keepResize' => '保留目前設定（進入浮動模式時預設停用）',
			'web.allowResize' => '允許調整大小',
			'web.disableResize' => '禁止調整大小',
			'web.resize' => '調整視窗大小',
			'web.sizeDescription' => 'interpreterSetWindowSize 的所有欄位皆為選填。寬高為網頁檢視區的邏輯像素（innerWidth/innerHeight），不含 Flutter 工具列與狀態區。X/Y 為視窗外框左上角的螢幕實體像素座標。首次進入浮動模式時，右上角預留 24 邏輯像素邊距。返回一般模式時先還原快取的位置與尺寸，再套用指定位置。',
			'web.modeDescription' => '空白欄位不會傳送。切換至 normal 時，先還原位置、尺寸與操作功能，再套用輸入的寬高。floating 預設置頂、可拖曳且不可調整大小。允許縮放可啟用邊緣縮放，與置頂設定互相獨立。',
			'web.normalDescription' => 'normal 一律允許調整大小，並還原標題列、系統選單及最大化／最小化／關閉功能。resizable: false 僅適用於 floating 模式。',
			'web.windowState' => 'SDK：視窗狀態',
			'web.windowTest' => '驗證視窗功能',
			'web.windowTestDescription' => '驗證會切換並還原目前的置頂狀態，再建立含中文參數的子視窗。請在子視窗讀取建立參數，完成後手動關閉。',
			'web.languageHeading' => '應用程式語言',
			'web.languageDescription' => 'changeLang 使用語言陣列的第一項（例如 [\'en\']）切換應用程式語言。預設跟隨裝置；system 可還原此設定。目前支援中文和英文，並以英文作為後備語言。',
			'web.chinese' => '中文',
			'web.systemLanguage' => '跟隨裝置語言',
			'web.results' => '呼叫結果',
			'web.waiting' => '等待呼叫…',
			'web.messagesHeading' => 'Flutter → JS：receiveFlutter',
			'web.messagesDescription' => '點選 Flutter 工具列的訊息或計數按鈕以檢視 {key, data}。依 key 處理 native.message / native.counter。傳送僅確認指令碼執行，不會等待網頁業務回覆。',
			'web.listen' => '開始監聽',
			'web.unlisten' => '停止監聽',
			'web.counter' => '原生計數：',
			'web.noMessages' => '尚未收到 Flutter 訊息',
			'web.listening' => '正在監聽 receiveFlutter',
			'web.notListening' => '已停止監聽；點選開始監聽即可恢復',
			'web.parameterWindow' => '譯員同傳 · 參數視窗',
			'web.testWindow' => '譯員同傳 · 視窗驗證',
			'web.runtimeHint' => '請先透過 Flutter 工具列的擴充按鈕註冊 runtimeBridge；移除後再次呼叫即可觀察失敗結果。',
			'web.bridgeReady' => '橋接已就緒',
			'web.bridgeUnavailable' => '橋接無法使用，請在 Flutter 工作區中開啟此網頁。',
			'web.userStopped' => '使用者已停止',
			'web.microphonePassed' => '檢測通過，麥克風已釋放',
			'web.microphoneStopped' => '檢測已停止',
			'web.microphoneRequesting' => '正在要求麥克風存取權限…',
			'web.insecureContext' => '請透過應用程式的本機示範或有效的 HTTPS 網頁開啟',
			'web.permissionTimeout' => '等待授權逾時，請停止後重試。',
			'web.deviceDisconnected' => '裝置已中斷連線',
			'web.microphoneActive' => '麥克風已開啟，請說話觀察音量',
			'web.verificationComplete' => '自動驗證完成',
			'web.checkComplete' => '30 秒檢測完成',
			'web.levelUnavailable' => '音軌已開啟；此環境不支援音量顯示',
			'web.permissionDenied' => '請檢查 Windows 麥克風與桌面應用程式存取設定、網站權限及 iframe 原則',
			'web.deviceMissing' => '找不到麥克風，請連接裝置後重試。',
			'web.deviceUnreadable' => '無法讀取裝置，請檢查驅動程式或其他應用程式是否正在使用。',
			'web.microphoneFailed' => '檢測失敗',
			'web.pageHidden' => '網頁已隱藏',
			'web.shortcutHeading' => '快捷键设置 · Debug',
			'web.shortcutDescription' => '可选择模拟设置测试或真实系统全局快捷键。真实绑定独立保存，下次启动此 Debug demo 时恢复。动作仅切换演示状态，不启动实际同传服务。',
			'web.shortcutMode' => '测试模式',
			'web.shortcutSimulated' => '模拟模式 · 不注册系统热键',
			'web.shortcutNative' => '真实模式 · 系统全局快捷键',
			'web.shortcutConnect' => '连接真实后端',
			'web.shortcutAction' => '测试动作',
			'web.shortcutInterpretation' => '切换演示同传状态',
			'web.shortcutSubtitle' => '切换演示字幕状态',
			'web.shortcutKey' => '功能键',
			'web.shortcutRecord' => '开始录制',
			'web.shortcutRecordHint' => '点击录制后按 Ctrl/Alt + 功能键；Esc 取消',
			'web.shortcutCheck' => '检查冲突',
			'web.shortcutSave' => '保存 / 更新所选动作',
			'web.shortcutEnable' => '启用 / 停用所选动作',
			'web.shortcutDelete' => '删除所选绑定',
			'web.shortcutRetry' => '重试注册',
			'web.shortcutRefresh' => '读取绑定 / 执行结果',
			'web.shortcutSimulationTests' => '模拟：故障注入与恢复测试',
			'web.shortcutSimulationHint' => '模拟状态与系统热键、真实配置完全隔离。模拟重启从内存快照恢复；刷新页面会清空模拟配置。',
			'web.shortcutFailure' => '下一次模拟保存失败',
			'web.shortcutFailureOccupied' => '系统组合键不可用',
			'web.shortcutFailureStore' => '配置保存失败',
			'web.shortcutInject' => '注入失败',
			'web.shortcutRestore' => '模拟服务重启',
			'web.shortcutSimFire' => '模拟触发所选动作',
			'web.shortcutVerify' => '运行隔离模拟测试集',
			'web.shortcutNativeTests' => '真实测试：焦点、后台与持久化',
			'web.shortcutNativeStep1' => '切换真实模式并保存绑定。将相同组合键分配给另一个动作，检查冲突提示。停用仍保留配置占位，删除或改键后才释放占位。',
			'web.shortcutNativeStep2' => '分别在 WebView 获得焦点、其他应用获得焦点、窗口最小化及隐藏到托盘时按键。每次被接受的操作都应增加真实计数，且不唤回窗口。',
			'web.shortcutNativeStep3' => '刷新页面，再完全退出并重启 Debug 应用。打开内置 demo，不再次保存，直接按已保存的快捷键验证恢复。',
			'web.shortcutNativeStep4' => '后台运行 1、5、30 分钟后读取结果，对照 fired/complete 记录与焦点状态。停用、删除后不应响应；测试结束请删除真实测试绑定。',
			'web.shortcutBindings' => '绑定与原生执行历史',
			'web.shortcutResults' => '测试结果',
			'web.shortcutEvents' => 'Web 动作计数与事件',
			'web.shortcutNativeHint' => 'Debug 主窗口真实注册系统热键。切到模拟模式后，已保存的真实绑定仍然有效；请明确停用或删除以释放。',
			'web.shortcutConflict' => '该组合键已分配给其他动作。请查看已有绑定，修改或删除后重试；本次设置未保存。',
			'web.shortcutOccupied' => '系统注册失败，组合键可能被系统保留或其他程序占用。请更换组合键，或释放占用后重试；原配置保留。',
			'web.shortcutSaveFailed' => '配置未能保存，保留原绑定；请查看结果中的清理错误。',
			'web.shortcutRevision' => '配置已被更新，请读取最新绑定后重新保存。',
			'web.shortcutInvalidKey' => '请使用 Ctrl 和/或 Alt + F1–F24（不含 F12）；暂不支持 Win/Meta 或纯修饰键。',
			'web.shortcutNotReady' => '网页尚未就绪，请加载完成后重新连接。',
			'web.shortcutPrecheck' => '未发现已配置的冲突；保存时才检查系统是否可注册。',
			'web.shortcutSaved' => '真实绑定已保存，请检查下方注册与投递状态。',
			'web.shortcutSimSaved' => '模拟绑定已保存，未注册系统热键。',
			'web.shortcutSelectSaved' => '请先保存所选测试动作。',
			'web.shortcutNativeUnavailable' => '真实测试需在 Debug 主窗口的内置 assets demo 中运行。模拟测试仍可使用；初始化失败时请查看后端结果。',
			'web.webShortcutHeading' => 'Web 配置驱动快捷键 · Debug',
			'web.webShortcutDescription' => 'Web 在启动和修改设置后发送完整配置；App 绑定并监听按键，命中后回传 action。输入期间暂停绑定。',
			'web.webShortcutConfig' => '配置（enabled、bindings）',
			'web.webShortcutApply' => '应用配置',
			'web.webShortcutPause' => '暂停 / 恢复',
			'web.webShortcutHint' => '初始停用。将 enabled 改为 true 并应用后可测试 F20；动作名和按键均可修改。每次替换本页面全部绑定。',
			'web.webShortcutEvents' => '收到的 App 动作',
			'web.webShortcutLegacy' => '下方为独立的持久化快捷键 API 测试区。',
			'native.showMain' => '顯示主視窗',
			'native.exit' => '結束應用程式',
			'native.secondaryTitle' => '譯員同傳 · 子視窗',
			'microphonePermission.title' => '麥克風授權',
			'microphonePermission.blockedTitle' => '麥克風存取受限',
			'microphonePermission.request' => ({required Object origin}) => '${origin}\n請求使用麥克風擷取語音。',
			'microphonePermission.blockedDescription' => '請在 Windows 隱私權設定中開啟麥克風及桌面應用程式存取，然後重試。',
			'microphonePermission.description' => '授權將保留，重新啟動後無需再次確認。\n仍須開啟 Windows 麥克風存取。',
			'microphonePermission.unknownStatus' => '系統狀態未知，請以實際擷取結果為準。',
			'microphonePermission.deny' => '拒絕',
			'microphonePermission.close' => '關閉',
			'microphonePermission.openSettings' => '系統麥克風設定',
			'microphonePermission.allow' => '允許',
			'shortcuts.conflict' => '此組合鍵已分配，請修改或刪除現有綁定。',
			'shortcuts.unavailable' => '系統無法註冊此組合鍵，請更換組合鍵或釋放佔用後重試。',
			'shortcuts.unsupportedKey' => '請使用 Control 或 Alt + F1–F24（不含 F12）。',
			'shortcuts.unsupportedScope' => '不支援此快捷鍵範圍。',
			'shortcuts.revision' => '設定已被其他視窗更新，請重新整理後儲存。',
			'shortcuts.persistence' => '設定儲存失敗，已保留原設定。',
			'shortcuts.forbidden' => '目前頁面無權管理這些快捷鍵。',
			'shortcuts.stale' => '頁面已變更，請重新連線。',
			'shortcuts.notReady' => '網頁尚未就緒。',
			'shortcuts.actionMissing' => '此動作未獲應用程式授權。',
			'shortcuts.backend' => '快捷鍵服務無法使用。',
			'shortcuts.invalid' => '快捷鍵請求無效。',
			'shortcuts.timeout' => '快捷鍵操作逾時，重試前請先確認已儲存的設定。',
			'shortcuts.closed' => '快捷鍵連線已關閉。',
			'shortcuts.cleanup' => '註冊清理失敗，請先重試再修改設定。',
			_ => null,
		};
	}
}
