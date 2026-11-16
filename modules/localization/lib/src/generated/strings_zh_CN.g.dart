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
class TranslationsZhCn extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsZhCn({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.zhCn,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <zh-CN>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsZhCn _root = this; // ignore: unused_field

	@override 
	TranslationsZhCn $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsZhCn(meta: meta ?? this.$meta);

	// Translations
	@override String get appTitle => '译员同传';
	@override String get workspaceTitle => '同传工作台';
	@override String get sendEvent => '发送 Flutter 事件';
	@override String get retry => '重试';
	@override String get webError => '网页加载失败';
	@override String get unsupported => '此版本仅支持 Windows';
	@override String get startupError => 'WebView2 初始化失败，请确认已安装 Microsoft Edge WebView2 Runtime。';
	@override late final Translations$closeConfirmation$zh_CN closeConfirmation = Translations$closeConfirmation$zh_CN.internal(_root);
	@override late final Translations$common$zh_CN common = Translations$common$zh_CN.internal(_root);
	@override late final Translations$developer$zh_CN developer = Translations$developer$zh_CN.internal(_root);
	@override late final Translations$workspace$zh_CN workspace = Translations$workspace$zh_CN.internal(_root);
	@override late final Translations$logs$zh_CN logs = Translations$logs$zh_CN.internal(_root);
	@override late final Translations$web$zh_CN web = Translations$web$zh_CN.internal(_root);
	@override late final Translations$native$zh_CN native = Translations$native$zh_CN.internal(_root);
	@override late final Translations$microphonePermission$zh_CN microphonePermission = Translations$microphonePermission$zh_CN.internal(_root);
	@override late final Translations$shortcuts$zh_CN shortcuts = Translations$shortcuts$zh_CN.internal(_root);
}

// Path: closeConfirmation
class Translations$closeConfirmation$zh_CN extends Translations$closeConfirmation$en {
	Translations$closeConfirmation$zh_CN.internal(TranslationsZhCn root) : this._root = root, super.internal(root);

	final TranslationsZhCn _root; // ignore: unused_field

	// Translations
	@override String get title => '关闭译员同传窗口？';
	@override String get description => '最小化到托盘后，主窗口的页面和本地服务会继续运行，其他窗口不受影响。退出应用将关闭所有窗口并停止本地服务。';
	@override String get skipForSession => '本次运行不再询问';
	@override String get skipForSessionHint => '以后关闭主窗口时直接最小化到托盘';
	@override String get cancel => '取消';
	@override String get exit => '退出应用';
	@override String get minimizeToTray => '最小化到托盘';
}

// Path: common
class Translations$common$zh_CN extends Translations$common$en {
	Translations$common$zh_CN.internal(TranslationsZhCn root) : this._root = root, super.internal(root);

	final TranslationsZhCn _root; // ignore: unused_field

	// Translations
	@override String get openLogs => '查看日志';
	@override String get languageToggle => '中文 / English';
	@override String get refreshPage => '刷新';
	@override String get goBack => '返回';
}

// Path: developer
class Translations$developer$zh_CN extends Translations$developer$en {
	Translations$developer$zh_CN.internal(TranslationsZhCn root) : this._root = root, super.internal(root);

	final TranslationsZhCn _root; // ignore: unused_field

	// Translations
	@override String get title => '译员同传 · 开发启动页';
	@override String get heading => '开发模式';
	@override String get description => '选择本地 HTML 目录，或输入网页 URL 进入应用。';
	@override String get directory => 'HTML 目录';
	@override String get directoryHint => '留空使用内置 demo，支持绝对目录路径';
	@override String get starting => '正在启动…';
	@override String get start => '启动服务并进入应用';
	@override String get url => '网页 URL';
	@override String get urlHint => '例如 http://localhost:5173 或 https://example.com';
	@override String get invalidUrl => '请输入有效的 HTTP/HTTPS 网页 URL，例如 http://localhost:5173';
	@override String get loadUrl => '加载网页';
}

// Path: workspace
class Translations$workspace$zh_CN extends Translations$workspace$en {
	Translations$workspace$zh_CN.internal(TranslationsZhCn root) : this._root = root, super.internal(root);

	final TranslationsZhCn _root; // ignore: unused_field

	// Translations
	@override String get registerRuntime => '注册 runtimeBridge';
	@override String get removeRuntime => '移除 runtimeBridge';
	@override String get noJsCall => '尚未调用 JS';
	@override String logsFailed({required Object error}) => '打开日志失败：${error}';
	@override String sendFailed({required Object error}) => '发送消息失败：${error}';
	@override String get messageSent => '已向网页发送消息';
	@override String get sendMessage => 'Flutter → JS 消息';
}

// Path: logs
class Translations$logs$zh_CN extends Translations$logs$en {
	Translations$logs$zh_CN.internal(TranslationsZhCn root) : this._root = root, super.internal(root);

	final TranslationsZhCn _root; // ignore: unused_field

	// Translations
	@override String get title => '译员同传 · 日志';
	@override String readFailed({required Object error}) => '日志读取失败：${error}';
	@override String get resume => '继续';
	@override String get pause => '暂停';
	@override String get clear => '清空显示';
	@override String get search => '搜索消息、来源或窗口 ID';
	@override String get allLevels => '全部级别';
	@override String summary({required Object count}) => '显示 ${count} 条 · 缓存最多 1000 条 · 最新在前';
	@override String get empty => '暂无匹配日志';
	@override String get window => '窗口';
}

// Path: web
class Translations$web$zh_CN extends Translations$web$en {
	Translations$web$zh_CN.internal(TranslationsZhCn root) : this._root = root, super.internal(root);

	final TranslationsZhCn _root; // ignore: unused_field

	// Translations
	@override String get pageTitle => '译员同传 · 桥接示例';
	@override String get heading => 'Flutter ↔ Web 桥接示例';
	@override String get bridgeWaiting => '等待桥接就绪…';
	@override String get microphoneHeading => '麦克风硬件检测';
	@override String get microphoneDescription => '仅在本机检测麦克风音轨和输入电平，不保存、不上传、不播放音频。请说话观察电平；手动检测最长 30 秒后自动释放。';
	@override String get microphoneStart => '开始检测';
	@override String get microphoneStop => '停止并释放';
	@override String get microphoneVerify => '自动验证（2 秒后释放）';
	@override String get microphoneIdle => '尚未检测';
	@override String get inputLevel => '输入电平';
	@override String get microphonePrompt => '点击检测以请求麦克风';
	@override String get promiseHeading => 'JS → Flutter：原生 Promise 与 SDK';
	@override String get promiseDescription => '先等待 interpreter.ready()。原生 callHandler 返回 {ok, result/error}，SDK call 返回 result，失败抛出带 code 的 Error。';
	@override String get rawCall => '原生 callHandler：窗口状态';
	@override String get rawError => '原生错误：INVALID_REQUEST';
	@override String get sdkError => 'SDK 错误：METHOD_NOT_FOUND';
	@override String get appInfo => '获取应用信息';
	@override String get ping => '测试 Ping';
	@override String get complex => '中文与嵌套对象';
	@override String get array => '数组';
	@override String get empty => '省略 data（默认 {}）';
	@override String get nullData => '显式 null（返回 null）';
	@override String get handlersHeading => '命名 handler 与动态注册';
	@override String get handlersDescription => '多 handler 验证分别调用 windowBridge、logBridge 和 echoBridge（key: invoke），并检查 logBridge 无法调用窗口方法。动态 handler 需先用 Flutter 工具栏的扩展按钮注册，移除后可再次观察失败。';
	@override String get multiHandler => '多 handler 验证';
	@override String get runtimeHandler => '调用 runtimeBridge';
	@override String get openLogs => '查看日志';
	@override String get writeLog => '发送 JS 日志（返回 null）';
	@override String get windowsHeading => '原生窗口';
	@override String get newWindow => '新建原生窗口';
	@override String get customWindow => '带参数创建窗口';
	@override String get windowContext => '读取当前窗口创建参数';
	@override String get pinWindow => '当前窗口置顶';
	@override String get unpinWindow => '取消置顶';
	@override String get restoreNormal => '恢复普通窗口（使用缓存）';
	@override String get pinDescription => '置顶按钮直接调用 interpreterSetPinned，唯一参数为布尔值：true 置顶，false 取消。';
	@override String get width => '宽度';
	@override String get height => '高度';
	@override String get keep => '保持';
	@override String get automatic => '自动/缓存';
	@override String get windowMode => '窗口模式';
	@override String get keepMode => '保持当前模式';
	@override String get floating => 'floating（悬浮窗口）';
	@override String get normal => 'normal（普通窗口）';
	@override String get resizePolicy => '悬浮缩放策略';
	@override String get keepResize => '保持当前（进入悬浮默认禁止）';
	@override String get allowResize => '允许缩放';
	@override String get disableResize => '禁止缩放';
	@override String get resize => '调整窗口尺寸';
	@override String get sizeDescription => 'interpreterSetWindowSize 的各字段均可选；宽高为网页视口逻辑像素（innerWidth/innerHeight），不包含 Flutter 工具栏和底部状态区；X/Y 为窗口外框左上角的屏幕物理像素坐标。首次进入悬浮默认右上角留 24 逻辑像素边距；返回普通窗口先恢复缓存，填写的位置字段优先。';
	@override String get modeDescription => '所有字段可选，留空不发送。切回 normal 时先恢复普通窗口的位置、尺寸和操作状态，再应用填写的宽高。进入 floating 默认置顶、允许拖动位置、禁止边缘缩放；指定“允许缩放”可开启，置顶与缩放能力独立。';
	@override String get normalDescription => 'normal 强制允许缩放并恢复标题栏、系统菜单、最大化/最小化/关闭操作；即使传入 resizable: false，也只在 floating 模式生效。';
	@override String get windowState => 'SDK：窗口状态';
	@override String get windowTest => '验证窗口功能';
	@override String get windowTestDescription => '综合验证会切换并恢复当前置顶状态，再创建一个带中文参数的副窗口。请在副窗口读取创建参数，验证结束后可手动关闭。';
	@override String get languageHeading => '应用语言';
	@override String get languageDescription => 'changeLang 读取语言数组的第一项（如 [\'en\']）切换 Flutter 应用语言；未设置时默认跟随设备。system 可恢复跟随设备，当前支持中文和英文。';
	@override String get chinese => '中文';
	@override String get systemLanguage => '跟随设备语言';
	@override String get results => '调用结果';
	@override String get waiting => '等待调用…';
	@override String get messagesHeading => 'Flutter → JS：receiveFlutter';
	@override String get messagesDescription => '点击 Flutter 工具栏“Flutter → JS 消息”或计数按钮，查看 {key, data}。按 key 处理 native.message / native.counter；发送只表示脚本执行，不等待网页业务回复。';
	@override String get listen => '开始监听';
	@override String get unlisten => '取消监听';
	@override String get counter => '原生计数：';
	@override String get noMessages => '尚未收到 Flutter 消息';
	@override String get listening => '正在监听 receiveFlutter';
	@override String get notListening => '已取消监听，点击开始监听可恢复';
	@override String get parameterWindow => '译员同传 · 参数窗口';
	@override String get testWindow => '译员同传 · 窗口验证';
	@override String get runtimeHint => '请先点击 Flutter 工具栏的扩展按钮注册 runtimeBridge；移除后再次调用可观察失败。';
	@override String get bridgeReady => '桥接已就绪';
	@override String get bridgeUnavailable => '桥接不可用，请在 Flutter 工作台中打开此页面';
	@override String get userStopped => '用户停止';
	@override String get microphonePassed => '检测通过，麦克风已释放';
	@override String get microphoneStopped => '检测已停止';
	@override String get microphoneRequesting => '正在请求麦克风…';
	@override String get insecureContext => '请通过应用本地 demo 或有效 HTTPS 打开页面';
	@override String get permissionTimeout => '授权等待超时，请停止后重试';
	@override String get deviceDisconnected => '设备断开';
	@override String get microphoneActive => '麦克风已打开，请说话观察电平';
	@override String get verificationComplete => '自动验证完成';
	@override String get checkComplete => '30 秒检测结束';
	@override String get levelUnavailable => '音轨已打开；当前环境不支持电平显示';
	@override String get permissionDenied => '检查 Windows 麦克风与桌面应用访问开关、网站权限和 iframe 策略';
	@override String get deviceMissing => '没有找到麦克风，请连接设备后重试';
	@override String get deviceUnreadable => '设备无法读取，请检查驱动或其他应用占用';
	@override String get microphoneFailed => '检测失败';
	@override String get pageHidden => '页面离开';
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
class Translations$native$zh_CN extends Translations$native$en {
	Translations$native$zh_CN.internal(TranslationsZhCn root) : this._root = root, super.internal(root);

	final TranslationsZhCn _root; // ignore: unused_field

	// Translations
	@override String get showMain => '显示主窗口';
	@override String get exit => '退出应用';
	@override String get secondaryTitle => '译员同传 · 副窗口';
}

// Path: microphonePermission
class Translations$microphonePermission$zh_CN extends Translations$microphonePermission$en {
	Translations$microphonePermission$zh_CN.internal(TranslationsZhCn root) : this._root = root, super.internal(root);

	final TranslationsZhCn _root; // ignore: unused_field

	// Translations
	@override String get title => '麦克风授权';
	@override String get blockedTitle => '麦克风访问受限';
	@override String request({required Object origin}) => '${origin}\n请求使用麦克风采集语音。';
	@override String get blockedDescription => '请在 Windows 隐私设置中开启麦克风及桌面应用访问，然后重试。';
	@override String get description => '授权将保存，重启后无需重复确认。\n仍需开启 Windows 麦克风访问。';
	@override String get unknownStatus => '系统状态未知，请以实际采集结果为准。';
	@override String get deny => '拒绝';
	@override String get close => '关闭';
	@override String get openSettings => '系统麦克风设置';
	@override String get allow => '允许';
}

// Path: shortcuts
class Translations$shortcuts$zh_CN extends Translations$shortcuts$en {
	Translations$shortcuts$zh_CN.internal(TranslationsZhCn root) : this._root = root, super.internal(root);

	final TranslationsZhCn _root; // ignore: unused_field

	// Translations
	@override String get conflict => '该组合键已分配，请修改或删除已有绑定。';
	@override String get unavailable => '系统无法注册该组合键，请更换组合键或释放占用后重试。';
	@override String get unsupportedKey => '请使用 Control 或 Alt + F1–F24（不含 F12）。';
	@override String get unsupportedScope => '不支持该快捷键作用域。';
	@override String get revision => '配置已被其他窗口更新，请刷新后重新保存。';
	@override String get persistence => '配置保存失败，已保留原配置。';
	@override String get forbidden => '当前页面无权管理这些快捷键。';
	@override String get stale => '页面已变更，请重新连接。';
	@override String get notReady => '网页尚未就绪。';
	@override String get actionMissing => '该动作未获应用授权。';
	@override String get backend => '快捷键服务不可用。';
	@override String get invalid => '快捷键请求无效。';
	@override String get timeout => '快捷键操作超时，重试前请先确认已保存的配置。';
	@override String get closed => '快捷键连接已关闭。';
	@override String get cleanup => '注册清理失败，请先重试再修改配置。';
}

/// The flat map containing all translations for locale <zh-CN>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsZhCn {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'appTitle' => '译员同传',
			'workspaceTitle' => '同传工作台',
			'sendEvent' => '发送 Flutter 事件',
			'retry' => '重试',
			'webError' => '网页加载失败',
			'unsupported' => '此版本仅支持 Windows',
			'startupError' => 'WebView2 初始化失败，请确认已安装 Microsoft Edge WebView2 Runtime。',
			'closeConfirmation.title' => '关闭译员同传窗口？',
			'closeConfirmation.description' => '最小化到托盘后，主窗口的页面和本地服务会继续运行，其他窗口不受影响。退出应用将关闭所有窗口并停止本地服务。',
			'closeConfirmation.skipForSession' => '本次运行不再询问',
			'closeConfirmation.skipForSessionHint' => '以后关闭主窗口时直接最小化到托盘',
			'closeConfirmation.cancel' => '取消',
			'closeConfirmation.exit' => '退出应用',
			'closeConfirmation.minimizeToTray' => '最小化到托盘',
			'common.openLogs' => '查看日志',
			'common.languageToggle' => '中文 / English',
			'common.refreshPage' => '刷新',
			'common.goBack' => '返回',
			'developer.title' => '译员同传 · 开发启动页',
			'developer.heading' => '开发模式',
			'developer.description' => '选择本地 HTML 目录，或输入网页 URL 进入应用。',
			'developer.directory' => 'HTML 目录',
			'developer.directoryHint' => '留空使用内置 demo，支持绝对目录路径',
			'developer.starting' => '正在启动…',
			'developer.start' => '启动服务并进入应用',
			'developer.url' => '网页 URL',
			'developer.urlHint' => '例如 http://localhost:5173 或 https://example.com',
			'developer.invalidUrl' => '请输入有效的 HTTP/HTTPS 网页 URL，例如 http://localhost:5173',
			'developer.loadUrl' => '加载网页',
			'workspace.registerRuntime' => '注册 runtimeBridge',
			'workspace.removeRuntime' => '移除 runtimeBridge',
			'workspace.noJsCall' => '尚未调用 JS',
			'workspace.logsFailed' => ({required Object error}) => '打开日志失败：${error}',
			'workspace.sendFailed' => ({required Object error}) => '发送消息失败：${error}',
			'workspace.messageSent' => '已向网页发送消息',
			'workspace.sendMessage' => 'Flutter → JS 消息',
			'logs.title' => '译员同传 · 日志',
			'logs.readFailed' => ({required Object error}) => '日志读取失败：${error}',
			'logs.resume' => '继续',
			'logs.pause' => '暂停',
			'logs.clear' => '清空显示',
			'logs.search' => '搜索消息、来源或窗口 ID',
			'logs.allLevels' => '全部级别',
			'logs.summary' => ({required Object count}) => '显示 ${count} 条 · 缓存最多 1000 条 · 最新在前',
			'logs.empty' => '暂无匹配日志',
			'logs.window' => '窗口',
			'web.pageTitle' => '译员同传 · 桥接示例',
			'web.heading' => 'Flutter ↔ Web 桥接示例',
			'web.bridgeWaiting' => '等待桥接就绪…',
			'web.microphoneHeading' => '麦克风硬件检测',
			'web.microphoneDescription' => '仅在本机检测麦克风音轨和输入电平，不保存、不上传、不播放音频。请说话观察电平；手动检测最长 30 秒后自动释放。',
			'web.microphoneStart' => '开始检测',
			'web.microphoneStop' => '停止并释放',
			'web.microphoneVerify' => '自动验证（2 秒后释放）',
			'web.microphoneIdle' => '尚未检测',
			'web.inputLevel' => '输入电平',
			'web.microphonePrompt' => '点击检测以请求麦克风',
			'web.promiseHeading' => 'JS → Flutter：原生 Promise 与 SDK',
			'web.promiseDescription' => '先等待 interpreter.ready()。原生 callHandler 返回 {ok, result/error}，SDK call 返回 result，失败抛出带 code 的 Error。',
			'web.rawCall' => '原生 callHandler：窗口状态',
			'web.rawError' => '原生错误：INVALID_REQUEST',
			'web.sdkError' => 'SDK 错误：METHOD_NOT_FOUND',
			'web.appInfo' => '获取应用信息',
			'web.ping' => '测试 Ping',
			'web.complex' => '中文与嵌套对象',
			'web.array' => '数组',
			'web.empty' => '省略 data（默认 {}）',
			'web.nullData' => '显式 null（返回 null）',
			'web.handlersHeading' => '命名 handler 与动态注册',
			'web.handlersDescription' => '多 handler 验证分别调用 windowBridge、logBridge 和 echoBridge（key: invoke），并检查 logBridge 无法调用窗口方法。动态 handler 需先用 Flutter 工具栏的扩展按钮注册，移除后可再次观察失败。',
			'web.multiHandler' => '多 handler 验证',
			'web.runtimeHandler' => '调用 runtimeBridge',
			'web.openLogs' => '查看日志',
			'web.writeLog' => '发送 JS 日志（返回 null）',
			'web.windowsHeading' => '原生窗口',
			'web.newWindow' => '新建原生窗口',
			'web.customWindow' => '带参数创建窗口',
			'web.windowContext' => '读取当前窗口创建参数',
			'web.pinWindow' => '当前窗口置顶',
			'web.unpinWindow' => '取消置顶',
			'web.restoreNormal' => '恢复普通窗口（使用缓存）',
			'web.pinDescription' => '置顶按钮直接调用 interpreterSetPinned，唯一参数为布尔值：true 置顶，false 取消。',
			'web.width' => '宽度',
			'web.height' => '高度',
			'web.keep' => '保持',
			'web.automatic' => '自动/缓存',
			'web.windowMode' => '窗口模式',
			'web.keepMode' => '保持当前模式',
			'web.floating' => 'floating（悬浮窗口）',
			'web.normal' => 'normal（普通窗口）',
			'web.resizePolicy' => '悬浮缩放策略',
			'web.keepResize' => '保持当前（进入悬浮默认禁止）',
			'web.allowResize' => '允许缩放',
			'web.disableResize' => '禁止缩放',
			'web.resize' => '调整窗口尺寸',
			'web.sizeDescription' => 'interpreterSetWindowSize 的各字段均可选；宽高为网页视口逻辑像素（innerWidth/innerHeight），不包含 Flutter 工具栏和底部状态区；X/Y 为窗口外框左上角的屏幕物理像素坐标。首次进入悬浮默认右上角留 24 逻辑像素边距；返回普通窗口先恢复缓存，填写的位置字段优先。',
			'web.modeDescription' => '所有字段可选，留空不发送。切回 normal 时先恢复普通窗口的位置、尺寸和操作状态，再应用填写的宽高。进入 floating 默认置顶、允许拖动位置、禁止边缘缩放；指定“允许缩放”可开启，置顶与缩放能力独立。',
			'web.normalDescription' => 'normal 强制允许缩放并恢复标题栏、系统菜单、最大化/最小化/关闭操作；即使传入 resizable: false，也只在 floating 模式生效。',
			'web.windowState' => 'SDK：窗口状态',
			'web.windowTest' => '验证窗口功能',
			'web.windowTestDescription' => '综合验证会切换并恢复当前置顶状态，再创建一个带中文参数的副窗口。请在副窗口读取创建参数，验证结束后可手动关闭。',
			'web.languageHeading' => '应用语言',
			'web.languageDescription' => 'changeLang 读取语言数组的第一项（如 [\'en\']）切换 Flutter 应用语言；未设置时默认跟随设备。system 可恢复跟随设备，当前支持中文和英文。',
			'web.chinese' => '中文',
			'web.systemLanguage' => '跟随设备语言',
			'web.results' => '调用结果',
			'web.waiting' => '等待调用…',
			'web.messagesHeading' => 'Flutter → JS：receiveFlutter',
			'web.messagesDescription' => '点击 Flutter 工具栏“Flutter → JS 消息”或计数按钮，查看 {key, data}。按 key 处理 native.message / native.counter；发送只表示脚本执行，不等待网页业务回复。',
			'web.listen' => '开始监听',
			'web.unlisten' => '取消监听',
			'web.counter' => '原生计数：',
			'web.noMessages' => '尚未收到 Flutter 消息',
			'web.listening' => '正在监听 receiveFlutter',
			'web.notListening' => '已取消监听，点击开始监听可恢复',
			'web.parameterWindow' => '译员同传 · 参数窗口',
			'web.testWindow' => '译员同传 · 窗口验证',
			'web.runtimeHint' => '请先点击 Flutter 工具栏的扩展按钮注册 runtimeBridge；移除后再次调用可观察失败。',
			'web.bridgeReady' => '桥接已就绪',
			'web.bridgeUnavailable' => '桥接不可用，请在 Flutter 工作台中打开此页面',
			'web.userStopped' => '用户停止',
			'web.microphonePassed' => '检测通过，麦克风已释放',
			'web.microphoneStopped' => '检测已停止',
			'web.microphoneRequesting' => '正在请求麦克风…',
			'web.insecureContext' => '请通过应用本地 demo 或有效 HTTPS 打开页面',
			'web.permissionTimeout' => '授权等待超时，请停止后重试',
			'web.deviceDisconnected' => '设备断开',
			'web.microphoneActive' => '麦克风已打开，请说话观察电平',
			'web.verificationComplete' => '自动验证完成',
			'web.checkComplete' => '30 秒检测结束',
			'web.levelUnavailable' => '音轨已打开；当前环境不支持电平显示',
			'web.permissionDenied' => '检查 Windows 麦克风与桌面应用访问开关、网站权限和 iframe 策略',
			'web.deviceMissing' => '没有找到麦克风，请连接设备后重试',
			'web.deviceUnreadable' => '设备无法读取，请检查驱动或其他应用占用',
			'web.microphoneFailed' => '检测失败',
			'web.pageHidden' => '页面离开',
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
			'native.showMain' => '显示主窗口',
			'native.exit' => '退出应用',
			'native.secondaryTitle' => '译员同传 · 副窗口',
			'microphonePermission.title' => '麦克风授权',
			'microphonePermission.blockedTitle' => '麦克风访问受限',
			'microphonePermission.request' => ({required Object origin}) => '${origin}\n请求使用麦克风采集语音。',
			'microphonePermission.blockedDescription' => '请在 Windows 隐私设置中开启麦克风及桌面应用访问，然后重试。',
			'microphonePermission.description' => '授权将保存，重启后无需重复确认。\n仍需开启 Windows 麦克风访问。',
			'microphonePermission.unknownStatus' => '系统状态未知，请以实际采集结果为准。',
			'microphonePermission.deny' => '拒绝',
			'microphonePermission.close' => '关闭',
			'microphonePermission.openSettings' => '系统麦克风设置',
			'microphonePermission.allow' => '允许',
			'shortcuts.conflict' => '该组合键已分配，请修改或删除已有绑定。',
			'shortcuts.unavailable' => '系统无法注册该组合键，请更换组合键或释放占用后重试。',
			'shortcuts.unsupportedKey' => '请使用 Control 或 Alt + F1–F24（不含 F12）。',
			'shortcuts.unsupportedScope' => '不支持该快捷键作用域。',
			'shortcuts.revision' => '配置已被其他窗口更新，请刷新后重新保存。',
			'shortcuts.persistence' => '配置保存失败，已保留原配置。',
			'shortcuts.forbidden' => '当前页面无权管理这些快捷键。',
			'shortcuts.stale' => '页面已变更，请重新连接。',
			'shortcuts.notReady' => '网页尚未就绪。',
			'shortcuts.actionMissing' => '该动作未获应用授权。',
			'shortcuts.backend' => '快捷键服务不可用。',
			'shortcuts.invalid' => '快捷键请求无效。',
			'shortcuts.timeout' => '快捷键操作超时，重试前请先确认已保存的配置。',
			'shortcuts.closed' => '快捷键连接已关闭。',
			'shortcuts.cleanup' => '注册清理失败，请先重试再修改配置。',
			_ => null,
		};
	}
}
