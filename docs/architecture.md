# 架构与项目结构

## 当前边界

工程采用 Dart Pub Workspace，保留桌面宿主并拆分 7 个模块。实现文件按职责组织，新增 web_server 作为独立可测试的 HTTP 基础设施模块。各模块 lib/ 根入口仅负责公开 export，具体实现放在 src/；跨模块只依赖公开入口，不导入其他 package 的 src/。

```mermaid
flowchart TD
  Host[desktop: bootstrap / DI / router / Windows adapter] --> Feature[interpretation: presentation / application]
  Host --> Core[core: AppInfo / DesktopWindows contracts]
  Host --> WebView[webview: runtime / document session / transport]
  Host --> Locale[localization]
  Host --> Server[web_server: loopback HTTP static service]
  Host --> Logs[logging: logger / viewer]
  Feature --> Logs
  Feature --> Core
  Feature --> WebView
  Feature --> Bridge[web_bridge: dispatcher / client]
  Feature --> Locale
  WebView --> Bridge
  Host --> Native[runner: Flutter hosting / window channel / Win32]
```

core、web_bridge 和 web_server 不依赖 Flutter、Riverpod、get_it 或平台插件。core 只声明契约，不放 Windows 默认实现。WebView 基础设施不引用业务模块；功能模块不访问 get_it、MethodChannel、HWND 或 WebView controller。实现由宿主组合根注入，业务通过 Riverpod provider 消费。

## 目录与职责

```text
apps/desktop/
  lib/
    main.dart                       # 仅调用 bootstrap
    di.dart / di.config.dart         # 宿主 injectable/get_it 注册
    router.dart / router.gr.dart    # 宿主路由与功能页面 wrapper
    src/
      bootstrap.dart                # 初始化、容器、Provider overrides
      app.dart                      # 开发前置页、启动状态、主题与业务路由
      desktop_runtime.dart          # WebView 与 HTTP 服务启动/关闭
      dev/developer_start_page.dart # 目录配置与启动按钮
      platform/windows/
        desktop_app_info.dart       # AppInfo 实现
        native_desktop_windows.dart # DesktopWindows 的 MethodChannel 实现
  assets/web/
    bridge.js                       # 通用桥接 SDK
    app.js                          # 页面绑定及基础消息 demo
    window_demo.js                  # 窗口创建参数和托盘配套验收场景
  windows/runner/
    flutter_window.cpp/.h           # Flutter engine 和窗口生命周期
    window_channel.cpp              # 创建参数、窗口状态与退出协调
    tray_icon.cpp/.h                # 独立隐藏宿主与进程级托盘
    win32_window.cpp/.h             # 通用 Win32 窗口
modules/
  core/lib/src/                     # AppInfo / DesktopWindows 契约
  web_bridge/lib/src/               # BridgeRegistry / BridgeDispatcher / BridgeClient
  webview/lib/src/                  # DesktopWebRuntime / AssetWebView
  web_server/lib/src/               # LocalWebServer (shelf / shelf_static)
  logging/lib/src/                  # AppLogger / LogTransport / LogViewerPage
  interpretation/lib/src/
    application/providers.dart      # 业务依赖入口与计数状态
    application/workspace_bridge.dart # 业务 RPC 方法注册，可脱离页面测试
    presentation/interpretation_page.dart # 功能 UI 与会话绑定
    demo/window_smoke_test.dart      # 显式启用的实机验收入口
  localization/                     # slang 输入、配置和生成输出
```

## 状态、依赖注入和路由

get_it/injectable 管理宿主服务的构造和生命周期；AppModule 注册 AppInfo 与 DesktopWindows。bootstrap 通过 Provider override 注入这两个契约，并拥有 DesktopRuntime 的生命周期。Riverpod 管理页面消费和计数状态，页面不直接查容器。

auto_route 注解仅保留在宿主 WorkspacePage wrapper。interpretation 不再依赖 auto_route，避免功能模块与宿主代码生成耦合。router 和 DI 的生成文件仍与源文件相邻，勿手改生成文件。修改注册或路由后执行 tool/generate.dart。

## 桥接与页面会话

WebView 内部按生命周期与平台传输分离：web_bridge_session.dart 中的 WebBridgeSessions 管理端点创建/移除、不可变快照、pending 清理和旧发送函数失效，不依赖 Widget 或 WebView2 controller；AssetWebView 负责原生 handler 绑定、JSON 脚本传输、导航和错误展示。重复 loadStop 保持幂等；异步通知合并后读取最新快照，避免父组件收到已失效的排队快照。公开类型继续由 interpreter_webview.dart 导出。

日志显示的数据规则位于纯 Dart LogBuffer：容量淘汰、sequence 去重、增量游标、清空显示和搜索索引独立于 UI。LogViewerPage 负责轮询、暂停和控件绑定。搜索文本在日志进入缓存时生成一次，清空时释放缓存但保留游标，不再重复读取被清空的历史。

BridgeRegistry 管理多个 handlerName，并支持动态注册/解绑；每个端点独立持有 BridgeDispatcher 和 BridgeClient。Dispatcher 执行业务 method 并规范返回，Client 负责 Flutter 主动请求、ID 关联、超时和结束等待。业务方法按系统/窗口/日志安装函数组织，由 createWorkspaceRegistry 组合，UI 不直接调用插件注册 API。参数/结果允许嵌套 JSON 和 null；完整格式及错误规则见 [桥接方案](bridge.md)。

AssetWebView 负责本地 HTTP 页面加载、WebView2 传输和文档生命周期。统一通过 onSessionChanged(WebBridgeSession?) 通知页面：非 null 提供 endpoints 命名会话快照，兼容默认 client/emit 简写；导航或主文档加载失败时变为 null，同时清理 pending 请求，UI 禁用发送入口。旧会话事件发送函数拒绝在新文档中继续使用，销毁 WebView 时结束 client。主文档网络或 HTTP 错误都使会话失效，错误后的 loadStop 不会恢复会话；子资源错误不使文档失效。加载失败提示在下次导航时重置。

这是对原来 onReady/onClientReady 两个独立回调的替换；调用方需要迁移到 onSessionChanged。消息 v1 格式和 window.* 方法保持兼容。

每个原生窗口有独立 engine、Riverpod 容器和 WebView 会话。窗口通道实现从 Flutter hosting 文件中拆出，生命周期所有权仍由主 FlutterWindow 管理；详见 [Windows 窗口方案](windows.md)。

## 本地资源、安全和平台范围

默认源仍为 assets/web/index.html，但由 LocalWebServer 以 loopback HTTP 提供，相对加载 CSS/JS；开发页可指定其他 HTML 目录，发布必须携带完整 data/flutter_assets。WebView2 用户目录仍位于 application support/WebView2，避免写安装目录。顶层导航只允许当前服务的 HTTP origin，桥接仅面向随包或开发者指定的可信目录，不开放远程站点或任意原生调用。

当前仅实现 Windows；macOS 需补 runner 和平台服务实现，不应在业务模块添加平台分支。同传 ASR、翻译、TTS 仍未接入；未来先在契约层定义服务、宿主注入实现、application 层管理会话。高频音频使用独立流或文件通道，RPC 只传控制指令和文本。

## 开发与验证

Windows 从共享盘开发需先执行 tool/prepare_windows_debug.ps1，再打开 windows-local.code-workspace，避免共享盘符号链接和长路径限制。准备脚本只增量复制，不清理已删除文件；重构后本地旧 windows_service.dart 已移除，其他历史副本请核对过期文件。

也可执行 tool/run_windows.ps1，统一完成本地准备和 flutter run，避免从共享工程误用当前文件的运行入口。默认目录 C:\si；准备脚本会拒绝网络盘目标。VSCode 本地 workspace 的 F5 仍使用同一准备脚本，CMake 源目录使用 workspaceFolder 相对配置，避免残留 X: / Y: 机器路径。

```powershell
flutter pub get
dart run tool/generate.dart
dart run tool/check.dart
cd apps/desktop
flutter run -d windows
# 实机窗口验收（默认关闭）
flutter run -d windows --dart-define=WINDOW_SMOKE_TEST=true
```

check.dart 依次执行静态分析、协议测试、HTTP 服务测试、业务桥接测试、日志与查看页测试、宿主开发页测试、JS 模拟测试及三个 JS 文件的语法检查；CI 使用相同入口，然后执行 release 构建。生成脚本使用 slang CLI 与宿主 build_runner。WINDOW_SMOKE_TEST 只在显式传入时运行，不能替代人工窗口关闭和跨应用遮挡验收。

## 扩展约定

新增 RPC 在 application 层注册并测试参数校验，不在 UI 或 WebView 传输层注册业务方法。新增系统能力先定义 core 契约，再在宿主平台目录实现、AppModule 注册及 bootstrap override。新增 UI 保持功能模块独立，路由由宿主 wrapper 组合。只有出现独立复用或构建边界需要时才新增 workspace package。


## 开发前置页、服务启动与退出

src/dev/developer_start_page.dart 仅在 Debug 显示。启动前填写 HTML 目录，或留空使用内置目录；点击后由 InterpreterApp.onStart 调用宿主 DesktopRuntime，初始化 WebView2、启动 shelf 静态服务并配置 contentUri，成功后进入工作台。目录错误保持前置页并允许修改后重试，启动期间禁止重复提交。Release/Profile 直接执行相同初始化后进入业务。热重载保留页面状态，热重启重新初始化。

目录优先级为开发页输入 > WEB_ROOT > 打包资源目录。SKIP_DEV_PAGE=true 或 WINDOW_SMOKE_TEST 仅用于自动进入；每个 engine 有自己的运行时和 HTTP 端口。服务所有权留在宿主，纯 Dart 模块只提供 start/stop，WebView 模块只消费 URI。详见 [本地服务](web-server.md)。

原生 TrayIcon 使用独立隐藏窗口承载通知图标。普通主窗口关闭只隐藏主窗口、保持 engine 和 HTTP 服务，副窗口显示独立；托盘恢复只显示主窗口的原 HWND，不联动其他窗口。主窗口隐藏时新建窗口照常显示。托盘不可用时保持前台而不是退出。只有显式退出才调用 prepareExit 卸载 UI、停止每个 server，之后销毁各窗口并结束进程。副窗口析构先清理 controller，防止消息重入半析构对象。详细生命周期和双窗口回归见 [窗口方案](windows.md)。

core.WindowCreateOptions 描述受支持的创建字段，application 层解析 JSON，宿主通过 MethodChannel 传入 Windows 构造器；目标窗口通过 window.getContext 读取自己的初始 data。具体格式不与 HTTP 服务器或路由绑定。

third_party 的原始 Dart 代码不纳入本工程风格检查；保留的本地 Windows 插件生命周期补丁通过原生构建和退出检查验证。


## 多 handler 框架与日志窗口

每个 WebView 控制器根据 BridgeRegistry.names 安装多个真实 addJavaScriptHandler。handlerName 与 method 是两层独立注册域；JS createClient(name) 的请求、反向方法表和事件按名称隔离。注册表变化自动绑定/解绑，导航/销毁结束对应会话。所有业务消息仍使用 v1 JSON 信封，空数据规则不变。详细 API、生命周期和迁移见 [桥接框架](bridge.md)。

AppLogger 的纯 Dart 入口为 logging.dart，UI 入口为 interpreter_logging.dart；LogTransport 由宿主 NativeLogTransport 实现。各 engine 的日志汇总到原生进程 broker，独立日志窗口按 sequence 增量读取，主窗口隐藏不联动日志窗口。日志窗口角色由 native getContext.role 指定，bootstrap 直接展示 LogViewerPage，不启动开发页、业务路由或 HTTP 服务。最多 8 个业务副窗口之外保留 1 个日志查看窗口。详见 [日志模块](logging.md)。


## 快捷键扩展设计（待实现）

快捷键的作用域、捕获、注册/触发、冲突与生命周期见 [快捷键方案](shortcuts.md)，配置模型见 [JSON Schema](shortcut-binding.schema.json)。采用独立 shortcutBridge、Dart 配置协调器与 JS/Flutter 焦点适配器，后台热键由进程级托盘服务持有。当前为设计契约，相关 RPC 与系统热键尚未接入。
