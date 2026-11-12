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
	@override String get blockedTitle => 'Windows 麦克风访问受限';
	@override String request({required Object origin}) => '${origin} 请求使用麦克风，用于译员语音采集。';
	@override String get blockedDescription => 'Windows 当前阻止麦克风访问。请在隐私设置中检查“麦克风访问”和“允许桌面应用访问麦克风”，然后回到网页重新检测。';
	@override String get description => '仅允许本次网页请求。Windows 隐私设置、设备静音或占用仍可能影响采集；此授权不会开启系统开关。';
	@override String get unknownStatus => '暂时无法确定系统访问状态，最终以设备采集结果为准。';
	@override String get deny => '拒绝';
	@override String get close => '关闭';
	@override String get openSettings => '打开系统麦克风设置';
	@override String get allow => '允许';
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
			'native.showMain' => '显示主窗口',
			'native.exit' => '退出应用',
			'native.secondaryTitle' => '译员同传 · 副窗口',
			'microphonePermission.title' => '麦克风授权',
			'microphonePermission.blockedTitle' => 'Windows 麦克风访问受限',
			'microphonePermission.request' => ({required Object origin}) => '${origin} 请求使用麦克风，用于译员语音采集。',
			'microphonePermission.blockedDescription' => 'Windows 当前阻止麦克风访问。请在隐私设置中检查“麦克风访问”和“允许桌面应用访问麦克风”，然后回到网页重新检测。',
			'microphonePermission.description' => '仅允许本次网页请求。Windows 隐私设置、设备静音或占用仍可能影响采集；此授权不会开启系统开关。',
			'microphonePermission.unknownStatus' => '暂时无法确定系统访问状态，最终以设备采集结果为准。',
			'microphonePermission.deny' => '拒绝',
			'microphonePermission.close' => '关闭',
			'microphonePermission.openSettings' => '打开系统麦克风设置',
			'microphonePermission.allow' => '允许',
			_ => null,
		};
	}
}
