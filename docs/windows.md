# Windows 多窗口、参数与托盘

## 原生窗口与应用生命周期

同一进程中的每个业务窗口独立承载 Flutter engine、WebView、桥接会话和本地 HTTP 服务。主窗口对象管理最多 8 个业务副窗口，日志窗口单独保留一个配额。系统托盘由独立的隐藏顶层工具窗口 InterpreterTrayHost 承载，图标不再依附业务主窗口 HWND；隐藏宿主也接收 Explorer 的 TaskbarCreated 广播。

普通关闭和退出应用是两条独立路径：

- 主窗口的标题栏关闭、Alt+F4（SC_CLOSE）和 WM_CLOSE：弹出“关闭译员同传窗口？”确认框。取消或 Esc 保持窗口；“最小化到托盘”先确认托盘可用，再只隐藏主窗口；“退出应用”使用全窗口 prepareExit 流程。重复关闭只显示一个确认框，启动页、加载中和启动失败页同样支持确认。
- “本次运行不再询问”只在成功最小化到托盘后生效，后续关闭直接隐藏主窗口；取消和退出不记忆该选择，重启恢复询问。隐藏时副窗口的显示、位置、置顶及自身 engine/服务保持独立，主窗口也保留 engine、JS、HTTP 服务与状态。
- 托盘单击/键盘激活或“显示主窗口”：只恢复主窗口原来的 HWND，不改变任何副窗口的可见性、位置、最小化或置顶状态，不重新启动进程、不重建正常隐藏的 engine。主窗口意外被外部销毁时，独立托盘仍可保活并在唤回时重建主窗口。
- 单独关闭副窗口：卸载其 UI、停止自己的 HTTP 服务、销毁该窗口，不退出主进程。
- 托盘菜单“退出应用”：通知所有 engine 的 prepareExit，卸载 UI 和停止 HTTP，再销毁窗口、移除托盘并发送进程退出消息。系统关机/注销仍可销毁应用。
- 托盘初始化或恢复失败：关闭操作保持主窗口可见并提示重试，不再回退到全应用退出。NIM_SETVERSION 失败时保留已创建的旧版图标，并兼容旧版通知格式。

main.cpp 不再使用“主窗口销毁即退出”的模板开关。FlutterWindow 拦截两种关闭消息后才交给 Flutter；显式销毁只在退出协调或系统关机时进行。析构时先执行 Destroy/OnDestroy，把 controller 指针置空后再释放成员，避免多引擎清理期间窗口消息重入半析构的 Flutter controller。

图标位于 Windows 通知区域，可能折叠在“隐藏的图标”中。停止 VSCode 调试或任务管理器强制结束进程仍会终止应用。

### 窗口显示独立性

主窗口不是副窗口的可见性父窗口。主窗口隐藏期间，副窗口仍可独立显示、操作、最小化、置顶和继续通过 JS 新建窗口；新窗口首帧不再受主窗口 backgrounded 状态控制。托盘恢复只显示主窗口。只有明确选择“退出应用”才结束整个进程及所有窗口。

## JS 创建窗口及数据传递

```javascript
const child = await interpreter.call('window.open', {
  title: '译员同传 · 会话窗口',
  width: 900, height: 640,
  x: 120, y: 100,
  alwaysOnTop: true,
  data: {
    sessionId: 'session-001',
    segments: [{text: '中文参数', start: 0}, null],
    settings: {language: 'zh-CN'}
  }
});
// 新窗口自己的页面读取创建上下文：
const context = await interpreter.call('window.getContext');
console.log(context.id, context.title, context.data);
```

| 字段 | 默认值 | 规则 |
| --- | --- | --- |
| title | 译员同传 - 副窗口 | 非空字符串，最多 128 个 UTF-16 单元，不含 NUL |
| width / height | 1100 / 720 | 外框物理像素；宽 320–4096，高 240–2160，整数 |
| x / y | 80 / 80 | 屏幕物理像素；整数 -32768–32767，可用于多显示器负坐标 |
| alwaysOnTop | false | 必须为布尔值 |
| data | null | 任意 JSON 值：对象、数组、标量或 null |

省略或传入 null options 会使用默认值。对几何/标题/置顶字段显式传 null、类型不符或使用未知字段会返回 INVALID_REQUEST，不创建窗口。data 通过 JSON 快照校验后经 MethodChannel 存入目标 FlutterWindow，避免命令行字符串拼接与跨窗口共享可变对象。窗口服务契约使用 core.WindowCreateOptions；业务参数解析集中在 createWorkspaceBridge。

window.open 返回新窗口的原生状态，不等待其网页 ready。window.getState 返回当前窗口 id/isMain/title/width/height/x/y/alwaysOnTop；window.getContext 在这些字段之外返回 data。id 仅是当前会话的 HWND 标识，不能持久化；JS 修改接收到的 data 不会改变原生保存的创建快照。

创建参数不包含任意远程 URL 或原生调用；HTML 根目录通过开发页或 WEB_ROOT 配置，见 [本地服务](web-server.md)。Debug 下每个新窗口仍先显示开发页，点击进入后网页会显示自己的创建上下文；WINDOW_SMOKE_TEST 可自动跳过开发页。

## 置顶

```javascript
await interpreter.call('window.setAlwaysOnTop', {enabled: true});
await interpreter.call('window.setAlwaysOnTop', {enabled: false});
```

通过 SetWindowPos(HWND_TOPMOST/HWND_NOTOPMOST) 控制当前 JS 所属窗口，返回值读取实际 WS_EX_TOPMOST；不允许使用任意窗口 ID 控制别的窗口。关闭到托盘、唤回时保留置顶状态。取消置顶仅回到普通 Z 序组，不保证窗口被其他应用遮挡。

## 代码位置

- core：DesktopWindows 与 WindowCreateOptions 契约。
- interpretation/application/workspace_bridge.dart：RPC 注册与参数校验。
- desktop/lib/src/platform/windows/native_desktop_windows.dart：MethodChannel 适配。
- runner/window_channel.cpp：窗口创建选项、上下文、置顶和退出协调。
- runner/flutter_window.cpp：engine/窗口所有权、隐藏/恢复与销毁。
- runner/tray_icon.cpp：独立托盘宿主、通知处理与菜单。
- assets/web/app.js、window_demo.js：按钮 demo 及 JS 实机验收。

Windows WebView 插件沿用 third_party/flutter_inappwebview_windows 的 0.6.0 生命周期补丁：最后一个 manager 销毁时在平台线程关闭/释放共享图形资源。LICENSE 和 PATCHES.md 保留，未修改全局 Pub 缓存。

## 验证

部分子窗口关闭的专门排查与修复见 [多窗口关闭排查](window-close-investigation.md)。宿主用 destroying 状态保护 OnDestroy 重入，关闭中的对象不参与窗口回收，退出时拒绝新建窗口。WebView 插件分离异步纹理注销和平台捕获对象的生命周期，并使迟到的 RPC 回调失效；补丁说明位于 third_party/flutter_inappwebview_windows/PATCHES.md。

带 pending RPC 的 8 个子 engine 关闭回归使用 WINDOW_LIFECYCLE_SMOKE_TEST=true、SKIP_DEV_PAGE=true 构建 Debug，再执行 tool/test_windows_lifecycle.ps1。它与下列托盘场景分别构建运行，测试结束后恢复普通 Debug 构建。

网页提供默认创建、带参数创建、读取创建参数、置顶/取消置顶、状态和综合验证按钮。

在本地 C:\si 构建并运行双窗口回归：
```powershell
cd apps/desktop
flutter build windows --debug --dart-define=WINDOW_SMOKE_TEST=true
cd ../..
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tool/test_windows_tray.ps1 -MinimumWindows 2 -VerifyWindowBridge
```

Debug 专用原生测试等待两个真实窗口出现，再执行标题栏系统关闭路径。带 --tray-smoke-report 参数时，Debug 专用应答器在确认框首帧后自动选择最小化，输出 TRAY_CLOSE_CONFIRMATION_SMOKE_TEST: passed（Release 移除此应答器）。跨多个消息循环检查：主窗口 HWND 有效且隐藏，副窗口 HWND、可见性、位置和置顶不变；Shell_NotifyIconGetRect 可找到独立托盘图标，通知唤回只恢复主窗口。最后再次隐藏并显式退出，要求退出码 0。取消、Esc、三种按钮及记忆语义另由 close_confirmation_test.dart 验证。-VerifyWindowBridge 还要求两个 engine 的真实 JS 报告通过：自定义标题/尺寸/初始置顶与嵌套 JSON 参数已在新窗口读取。

双窗口独立性回归在 HTTP 静态页面上执行，报告及 stdout/stderr 位于本地 apps/desktop/build。

测试调用真实通知处理函数，未模拟鼠标点击通知区域；右键菜单、Explorer 重启、系统关机及跨应用遮挡仍需人工补验。测试代码不编入 Release。



独立显示语义的最终回归报告：tray-smoke-dd7c579954a64a03953d45af8af40797.json。windowsBefore=2、mainHiddenOtherWindowsUnchanged=true、trayIconPresent=true、sameWindowsRestored=true，进程退出码 0；JS 窗口创建配置和数据回传报告均通过。


## 同传窗口模式与拖动

网页可直接调用 `interpreterSetPinned(bool)` 和 `interpreterSetWindowSize({width?, height?, mode?, resizable?, x?, y?})`。floating 自动置顶并隐藏标题栏、系统按钮与 Flutter 工具栏，默认可拖动位置，禁止边缘缩放；显式 `resizable: true` 开启缩放。normal 始终强制允许缩放，忽略业务传入的 false，确保标题栏、系统菜单及窗口按钮完整可用。切回 normal 恢复进入悬浮前的位置、尺寸、最大化状态、窗口样式及置顶状态，重新支持标题栏、系统菜单和边缘操作；normal → normal 只调整传入的维度。所有字段均可省略；省略 mode 保持当前模式，省略宽高保持对应尺寸。floating → normal 若显式指定 x/y/宽高，则在恢复缓存后逐项覆盖指定字段；省略 resizable 保持当前策略，首次进入 floating 默认禁止缩放。首次进入 floating 默认放到当前显示器工作区右上角，顶部及右侧留 24 逻辑像素；已悬浮时调整尺寸不会重新定位。主窗口启动在鼠标所在工作区水平居中、纵向取剩余空间的 40%，首次显示前完成；副窗口和托盘恢复保持既有定位。x/y 为虚拟桌面物理像素，支持负坐标，此 JS 接口宽高为网页视口逻辑像素（window.innerWidth/innerHeight），宿主补足 Flutter 界面占用空间；原生内部 setWindowSize 与 clientWidth/clientHeight 仍使用客户区逻辑像素。

正常/悬浮模式均支持从空白或普通内容区域按住鼠标左键拖动，保留输入框、按钮、链接、滑块、可编辑区域及滚动交互。网页监听由宿主自动注入，Flutter 界面有独立背景拖动处理。详细参数、示例与测试命令见 [网页 JS 接入说明](web-page-js-integration.md)。

2026-11-10：Windows ARM64 Debug 原生集成测试通过 6 次真实 JS 模式切换，验证实际标题栏/缩放样式、客户区与网页视口尺寸、两种初始置顶状态的恢复，以及网页文档不重载。退出码为 0。网页拖动判定、Flutter 背景与控件排除另由 JS/Widget 测试覆盖。

## 独立日志窗口

window.openLogs（默认端点或 windowBridge）打开/聚焦进程内唯一日志查看窗口。关闭后重新打开会新建查看页并读取当前历史；主窗口关闭到托盘不改变它的显示状态。原生角色为 logs，bootstrap 直接展示 LogViewerPage，不启动 WebView 或本地服务器。角色在启动 engine 前确定，创建窗口先移交给所有权容器后再返回响应，避免回调重入未托管的窗口。原生日志 broker、单例复用与完整三窗口回归见 logging.md / validation.md。

## 打包版本与 build 自动编号（2026-11-13）

应用版本显示为 version+build，例如 2.3.8+43。version 由 Release 标签 v2.3.8（或2.3.8）决定；本地/手动打包可传 -ReleaseVersion，不指定时使用 apps/desktop/pubspec.yaml 的版本。正式 Release 使用三段数字，每段不超过65535，暂不接受预发布后缀。

本地 package_windows.ps1 每次新打包默认自动递增 build，不修改源码 pubspec。计数保存在当前用户 LocalAppData/SimultaneousInterpreter/packaging/build-number.json，跨本地工作目录保留，以 pubspec build 为最低基线；进程锁避免并发重复，原子替换并保留备份。失败的打包也可能消耗编号，不回退复用。Windows build 范围1～65535，超限明确失败。

CI 由 Windows validation 的 version job 统一计算“pubspec基线 build + github.run_number”。新流水线递增，同一流水线的两种架构和重试使用相同身份，universal合并沿用输入版本，不再次递增。CI 是正式发布编号来源，本地开发计数独立；需要复现 CI 产物时显式传入其 -BuildNumber。

发布 GitHub Release 后自动触发构建，取 release.tag_name 设置 version。普通分支 push/PR 使用 pubspec 的 version；workflow_dispatch 新增 release_version 输入。不会自动创建 Release 或修改标签。

例：./tool/package_windows.ps1 -Architecture arm64 -ReleaseVersion v2.3.8 自动分配新 build，并通过 Flutter --build-name/--build-number 写入 exe；安装器、便携包文件名、package-version.json 与二进制版本一致。手工合并双架构时应先确定同一个 -BuildNumber，再传给两个构建脚本。

-SkipBuild 只用于复打包已有二进制，必须用 -ReleaseVersion/-BuildNumber 指定其实际身份；脚本检查 exe ProductVersion，拒绝将旧 exe 重命名为新 build。若需要新 build，必须重新构建。自动验证见 tool/test_package_version.ps1（已加入 tool/check.dart）。

CI 打包工具会复用 Runner 已有且版本 >=6.3 的 Inno Setup；无需强制安装6.4.3。只有缺失或版本不足时才安装/升级，并将已验证的 ISCC 目录加入后续步骤 PATH。两个架构和 universal 使用相同检测逻辑。
