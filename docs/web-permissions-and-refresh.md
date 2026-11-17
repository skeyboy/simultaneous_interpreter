# 在线页面麦克风权限与刷新

## Windows Flutter 刷新后设备列表恢复（2026-11-16）

本轮人工复现：译员页面刷新后列表为空，首次点击下拉框只出现默认设备，再次点击才显示全部设备。宿主保存的站点授权仍存在；Web 译员入口的 `initialize(0, true)` 跳过了权限恢复，下拉框仅在 focus 后异步恢复设备信息，原生下拉菜单打开时使用了尚未更新的列表。仅修正平台识别和权限探测并不足以修复首次进入的问题。

Web 修复位于 `web/conference-translation-control/src/components/control/hooks/useMicrophone.ts`、`useDeviceDetection.ts` 和 `src/view/interpreter/hooks/useInterpreterAudio.ts`：

- Windows Flutter 优先采用浏览器采集路径，避免持久化的 Electron `deviceType` 将其分派到 IPC 路径。
- 包括最小初始化在内，先通过 `getUserMedia({audio:true})` 到达宿主授权处理，再在探测音轨存活期间读取真实设备名称；不以浏览器 profile 的 Permissions API 状态替代真实访问结果。并发探测合并，设备列表或名称延迟时重试，成功或失败均释放探测音轨。
- 最小初始化只恢复设备和默认选择，不创建录音流。译员页面在该过程完成前禁用设备选择；探测后避免立即再次枚举并用受限结果覆盖完整列表。忽略迟到的旧枚举结果；有完整快照时，浏览器返回非空但无名称的受限列表不会被当作硬件移除。快照仅用于显示，后续实际访问仍经过宿主、浏览器和系统检查。
- Flutter 授权持久化及 WebView2 `SavesInProfile=FALSE` 策略保持原样。

验证：新增 `scripts/test-windows-microphone-refresh.cjs`，覆盖刷新后的新文档、旧平台配置、浏览器权限状态与宿主授权不一致、最小初始化、下拉框初始化忙状态、重复枚举、并发探测、设备/名称延迟、受限列表覆盖和音轨释放。修复前的设备检测代码运行该测试会因未发起实际采集而失败。Flutter WebView 会话/麦克风弹窗共两项测试通过；译员桌面入口、组件和原生快捷键回归通过。两轮 Web 完整构建均通过，第二轮耗时 6 分 36 秒，日志位于本地 `build/microphone-refresh-20261116/web-build-v2.log`。

使用 `npm run dev -- --host 127.0.0.1` 启动开发服务，地址 `http://127.0.0.1:8081/`。第二轮修复后，用户在 Windows Flutter 客户端整页刷新核验，反馈“首次打开就有完整设备，录音正常”。本轮自动真实设备探测入口构建因运行中应用锁定 WebView2Loader.dll 未完成，未将其计为通过；实际设备结果来自上述人工核验，临时入口未加入业务工程。

## 页面右键菜单（2026-11-16）

仅 Debug 的主窗口和业务副窗口提供“刷新”“返回”“查看日志”右键菜单；Release 不显示宿主右键菜单，也关闭浏览器和页面自定义菜单。没有历史记录时返回置灰；刷新读取当前 WebView URL，保留当前路由、query 和 hash，返回调用当前 WebView 的历史后退。“查看日志”使用现有独立日志窗口服务，不依赖页面是否能后退。菜单文案随宿主语言切换，已覆盖现有九种语言。

打包的 Debug 应用通过 PACKAGED_APP=true 隐藏宿主顶部调试工具栏和底部 JS 调用状态栏，WebView 占满可用区域。查看日志入口移到页面右键菜单；本地开发启动保留原工具栏供联调。模块通过回调连接日志服务，不直接依赖 Windows 通道；日志窗口打开失败时显示提示。

实现位于 `modules/webview/lib/src/web_context_menu.dart`：Flutter 捕获鼠标右键，在页面位置显示菜单；InAppWebView 的 disableContextMenu=true 关闭浏览器默认菜单，document-start 注入脚本抑制页面自定义菜单。没有改动 Web 仓库源码。菜单项、禁用历史、刷新/返回动作与普通左键行为由 Widget 测试覆盖，原 WebView 会话/刷新回归继续通过。

网页 contextmenu 同时通过内部 `__interpreterContextMenu` handler 通知宿主，可在 WebView 接管鼠标输入时触发菜单，与 Flutter 指针入口共用弹窗并去重。两个入口均受 kDebugMode 限制；Release 页面事件不向宿主转发，宿主 handler 也拒绝直接调用。坐标、当前文档、控制器和同源校验通过后才显示。测试覆盖不经过 Flutter 指针的页面事件、Release 禁用、无效坐标和其他来源拒绝。

布局采用紧凑的 Windows 桌面菜单样式：左侧 16 像素图标、Segoe UI 字体、32 像素菜单行、细边框与浅阴影，支持亮/暗主题及窗口边缘避让。返回同时检查原生 canGoBack 和真实历史的前一项，排除初始化空白页及宿主不允许加载的来源；不以 JS history.length 判断。菜单打开期间监听 HistoryChanged、页面开始和完成加载事件，重新检查返回状态；丢弃旧查询结果，点击前再次核验。相关菜单、历史与平台通道回归共 7 项通过。

更新：2026-11-12。当前桌面宿主仅支持 Windows / WebView2。已实现宿主授权弹窗、Windows 设备访问状态查询、系统设置入口，以及导航/销毁/超时后的拒绝处理。不支持的宿主平台返回拒绝。

授权弹窗文案集中在 `modules/localization/lib/i18n/*.i18n.json` 的 `microphonePermission` 分组，已覆盖现有 9 种语言。请求来源使用 `$origin` 插值；弹窗打开期间切换语言会更新文案并保留待决请求。Web demo 原有文案继续使用 localization 的 `web` 分组。

弹窗采用紧凑布局：最大宽度 420 逻辑像素，窄窗口两侧各留 20 像素；来源与用途分行，主要说明精简为约 2～3 行，保留重启记忆授权和 Windows 权限前提。系统设置作为说明下方的次要入口，底部只显示拒绝/允许（受限时为关闭）。保留完整来源，长网址自动换行；大字体和窄窗口允许内容滚动、按钮纵向排列，不截断授权信息。截图和 widget 检查覆盖中文、英文、受限状态，以及 320×480 窗口下德语长来源和 1.4 倍文字缩放；该布局调整不改变授权规则。

弹窗语言同步沿用 pnuts-app：主动读取 `recordinginitData.setlocale`。页面加载完成时先同步再发布会话；权限请求通过来源与资源检查后、显示授权弹窗前再次同步，因此不要求 Web 页面刷新或主动发送 changeLang。存储读取超时（2 秒）、JSON 无效或不支持的语言不改变当前宿主语言；导航后迟到的结果会被丢弃。

## 当前 Windows 授权流程

1. 网页调用 getUserMedia，宿主只处理单项 MICROPHONE。摄像头、混合/重复/空资源、不安全上下文及与配置/当前页面不同源的请求直接拒绝。
2. 通过原生 `DeviceAccessInformation.CreateFromDeviceClass(AudioCapture).CurrentStatus()` 读取系统访问状态。该查询不会主动打开设备或修改隐私开关；返回 unspecified、接口缺失、查询失败或 3 秒超时均按“未知”提示，不能当作已获系统授权。
3. 系统返回 DeniedByUser / DeniedBySystem 时，弹出 Windows 访问受限提示，不提供允许按钮。用户可关闭，或点击“打开系统麦克风设置”打开固定 URI `ms-settings:privacy-microphone`；本次请求返回拒绝，设置完成后由网页重试。应用不会自动修改系统开关。
4. 状态为 Allowed 或未知时，先查询当前 Windows 用户按完整 origin 保存的成功授权；已有授权则直接返回 GRANT，无需弹框。没有授权才显示来源和用途，提供“允许 / 拒绝 / 打开系统麦克风设置”。点击允许后再次核对当前地址、文档 generation 和窗口存活状态，才记录并返回 GRANT；Allowed 仅为系统辅助状态，不代表用户已允许新网站，也不能证明设备存在、未静音或未占用。
5. 成功授权持久化到 Windows 当前用户注册表 `HKCU\Software\SimultaneousInterpreter\Permissions\Microphone`，值名为规范化 scheme + host + 有效端口，DWORD=1 表示已允许（资源固定为单项麦克风）。窗口关闭不删除记录，跨窗口、应用退出及重新启动继续复用；每次请求从宿主读取最新记录，避免其他窗口撤销后仍用旧内存缓存。其他来源、端口或资源不能复用。Windows 明确拒绝会删除该来源记录并提醒。拒绝、超时、导航取消的待决请求不保存为允许，下次仍可询问。存储失败/超时按拒绝处理，不误报保存成功。并发待决请求共用一个弹窗。
6. 弹窗不能通过点击背景关闭；Esc/返回、60 秒超时、导航、文档加载失败、取消权限请求或窗口销毁均拒绝待决请求，并移除该请求自己的路由。已完成的同源会话授权不因刷新而失效。迟到选择不能授权新页面。设置入口只在用户点击后打开，不通过网页 bridge 暴露任意设置 URI。

重复弹框根因：原生设置 `SavesInProfile=FALSE`，每次权限请求会回到宿主；旧宿主又无条件调用 askMicrophone，且没有保存成功授权。现保留浏览器不持久化策略，改由 Windows 宿主显式持久化并复用已同意的来源，同时每次重新核对系统状态、来源与文档有效性。系统查询未知并不撤销已明确同意的站点，但最终硬件访问仍由 Windows/WebView2 执行。站点授权记录不是 Windows 全局隐私开关，也不保存音频数据。

在线站点的协议、主机和端口相同即可跨重启复用。内置本地服务使用随机端口；重启后端口变化会被视为新来源，仍需确认，不对所有 localhost/loopback 端口整体放行。

持久化验证（2026-11-12）：Windows ARM64 Debug 原生宿主构建通过；使用三个独立应用进程对测试来源执行“保存并退出 / 新进程读取 / 撤销并读取”，结果依次为 `stored=true / true / false`，没有访问麦克风，测试来源记录已撤销。报告位于 `C:\si-mic-persist-1112\probe-write.json`、`probe-read.json`、`probe-revoke.json`；测试入口只存在于验证目录，未加入业务工程。桌面端 28 项测试、静态分析、语言资源与 demo 资源释放检查通过；补充覆盖全新 WebView 实例复用宿主记录、系统拒绝删除持久授权及存储读取失败时拒绝访问。

授权复用修正验证：静态分析无问题；桌面端 28 项测试通过；全部语言键名与插值校验、demo 资源释放测试通过。回归覆盖同源重复请求/刷新无需确认、已授权时状态 API 不可用、跨端口/摄像头不可复用、系统拒绝使旧授权失效、系统恢复后重新确认，以及拒绝后再次提醒。本轮未新增真实设备验收。

Windows 使用系统的桌面应用麦克风访问规则，不使用 Android RECORD_AUDIO 式运行时授权。当前没有 macOS/Android 宿主，本轮不宣称实现 TCC、entitlement 或 Android runtime permission 流程。此次更新的测试为模拟平台通道与 widget 测试；之前真实音轨成功记录不等于本版弹窗和 Windows 隐私开关组合已实机验收。

2026-11-12 验证：Windows ARM64 Debug 构建通过；`flutter analyze --no-pub` 无问题；桌面端 27 项测试通过；新增/扩展场景涵盖用户允许和拒绝、单项资源限制、来源及端口、重复请求合并、背景点击不关闭、Esc 拒绝、导航/超时/销毁拒绝、Windows 两种明确拒绝状态、打开设置通道、状态 API 不可用仍需用户决定；demo 资源释放 JS 测试通过。

## 麦克风访问修复

### 使用 assets 本地 demo 检测硬件

打开应用的默认本地 demo（开发启动页不填写在线 URL，直接进入工作台），页面顶部提供“麦克风硬件检测”。本地 assets 通过宿主的 `127.0.0.1` HTTP 服务加载，浏览器将其作为安全上下文，经过与在线业务页相同的 `AssetWebView.onPermissionRequest` 回调。

- “开始检测”：请求 `getUserMedia({audio:true, video:false})`，显示音轨数、设备名称、采样率及音轨状态；说话时可观察输入电平。30 秒后自动停止。
- “停止并释放”：立即停止所有音轨、关闭 AudioContext，不连接扬声器。
- “自动验证”：获取音轨，2 秒后停止；结果 `passed=true` 需同时满足音轨数大于零、音轨曾处于 live 状态、停止后所有音轨均 ended。
- 未获授权、无设备、设备不可读时显示具体错误与排查提示；等待宿主授权的时间调整为 70 秒，覆盖系统状态查询及 60 秒弹窗时间；取消或超时后的迟到授权也立即释放音轨。离开页面时自动清理。

不会保存、上传或播放音频。音轨成功不代表环境一定有声音；设备静音或无声环境仍可能显示 live。页面不输出设备 ID。

实现：`apps/desktop/assets/web/microphone_demo.js`，网页接口 `window.microphoneDemo.verify()` 返回最终报告，便于宿主通过既有 callJsFunction 做集成验收；用户按钮与该接口走同一实现。`node tool/test_microphone_demo.cjs` 验证自动释放、取消、拒绝及超时后迟到授权的清理；真实硬件仍需应用内验收。

已确认的链路：AssetWebView 缺少 onPermissionRequest → Windows Dart 控制器返回 null → 原生 PermissionRequestCallback 对 null 解引用/取 Map，可能闪退。原缺省 DENY 并不是完整保障，因为执行 DENY 之前会先解码返回值。本轮修复空值/非 Map 的解码，走默认拒绝；正常结果才进入授权处理。

AssetWebView 显式返回 PermissionResponse：只对当前加载的、与启动业务来源同源且经用户允许的单项 MICROPHONE 请求返回 GRANT；要求 HTTPS 或精确 localhost / 127.0.0.1 / IPv6 loopback 的 HTTP。摄像头、混合资源、空资源、跨源和端口不符均拒绝。异步获取当前地址期间发生导航/销毁也拒绝。

此前按业务来源自动授权的实现已被上述宿主询问流程替代。Windows 隐私设置、设备可用性和网页 Permissions-Policy 仍由系统及浏览器执行；应用不会修改系统开关，也不对局域网普通 HTTP 使用不安全浏览器启动参数。

原生异步权限闭包现在强持有 COM 请求参数，不捕获裸 this；迟到响应在 WebView 销毁后按拒绝处理，并防止 deferral 重复完成。支持的 WebView2 Runtime 通过 SavesInProfile=FALSE 避免新决策持久化。旧版本已保存在 profile 的站点拒绝可能仍影响行为，需要在开发测试 profile 中清除对应站点权限再重试，不应直接删除用户整个 WebView 数据目录。

permission_plus 不是缺失 WebView 回调和原生 null 解码的修复，本轮没有增加此依赖。其 pub.dev 页面提供了 Windows 支持说明，但包级“权限已允许”也不能证明设备存在或未占用。实际系统开关按 Microsoft Windows 麦克风说明检查，最终以真实 getUserMedia 的结果为准。

本轮验证：静态分析无问题；桌面端 25 项测试通过（新增来源、整数资源、HTTPS/localhost、摄像头拒绝及导航期间权限失效场景）；原生权限回调与原有 JS 回调测试通过；Windows ARM64 Debug 构建通过。独立入口在真实 WebView2 的 loopback 页面调用 `getUserMedia({audio:true,video:false})`，结果为 `secureContext=true, mediaDevices=true, audioTracks=1, live=true, stopped=true`，已取得真实音频轨并立即停止，未保存音频。结果保存在 `C:\si-microphone-1111\probe-result.json`。该测试不代表已访问用户的具体在线业务站点，也没有测试系统开关关闭的机器；测试入口未提交到业务应用。

## 现状与原因

- `DesktopWebRuntime.contentUri` 支持在线 HTTP/HTTPS 页面，`AssetWebView` 限制顶层导航为相同 scheme/host/port。
- vendored Windows 插件已将 WebView2 `PermissionRequested` 转发为 Dart `onPermissionRequest`。修复前 `AssetWebView` 未安装该回调，返回 null 又触发原生解码缺陷，不能安全进入缺省 DENY。修复后已按上述策略明确返回授权结果。因此能打开网页不等于网页能访问麦克风。
- `parseWebPageUrl` 允许局域网 HTTP 地址，这是页面加载能力；它不使该地址成为可录音的安全上下文。例如 `http://192.168.0.15:8081` 通常不能调用 getUserMedia。正式环境使用证书有效的 HTTPS；本机调试可用 localhost / loopback，最终检查 `window.isSecureContext`。
- 当前 WebView2 使用持久化 userDataFolder。网站权限的保存必须明确指定策略，不能把“本次允许”无意保存为长期授权。

## 三层条件

| 层级 | 条件 | 处理位置 |
| --- | --- | --- |
| 网页 | 安全上下文；页面策略允许 microphone；跨源 iframe 获得 Permissions-Policy / allow 委派 | 网站部署、响应头和 iframe |
| 宿主 | 对请求来源及资源做判断，并取得用户同意 | Dart 权限协调器与宿主对话框 |
| Windows | 麦克风访问及“允许桌面应用访问麦克风”已开启，设备可用 | Windows 隐私设置、音频设备 |

宿主返回 GRANT 只代表网站层允许，不能覆盖 Windows 隐私开关、企业策略、设备缺失或占用。

## 后续扩展建议（与上文已实现流程区分）

1. 新增独立 `WebPermissionCoordinator`，从 `AssetWebView.onPermissionRequest` 接入；不通过网页 JS bridge 暴露直接授予权限的方法。
2. 第一阶段仅支持 `PermissionResourceType.MICROPHONE`。拒绝空请求、未知资源及摄像头等未实现资源；混合请求不整体放行，网站按需分开请求音频。
3. 将请求 origin 规范化为 scheme + host + 有效端口，与当前顶层文档及启动允许来源比较。路径不参与权限键。HTTP 只接受明确的 localhost/loopback 开发来源；HTTPS 仍须由浏览器验证证书，不绕过证书错误。localhost 后缀匹配或字符串前缀匹配不能用于授权。
4. 首版只允许当前顶层同源请求。第三方 iframe 即使浏览器允许委派，宿主仍默认拒绝；以后如有需求，按“顶层 origin + 请求 origin + resource”独立增加白名单与授权。Dart 现有请求数据不包含可靠 frame 身份，不能把同源请求宣称为仅主 frame 请求。
5. 宿主显示“https://example.com 请求使用麦克风”，提供“本窗口会话允许 / 拒绝”。来源文本由原生请求生成，显示完整 origin；不使用网页提供的网站名称作为身份依据。取消、超时、窗口销毁及文档导航均按拒绝完成。
6. 成功授权已按上文持久化，拒绝结果不作为自动放行依据。后续可提供“重置此网站权限”入口，清除决定后由网页重新请求；已有音轨须停止或通过重新加载结束，单纯删除授权记录不会自动撤回现有流。
7. 多个请求串行展示，相同 origin/resource 合并等待结果；设有界等待时间。对话框结果返回前再次核对 window、文档 generation、当前 origin，过期则拒绝。关闭窗口、导航或超时后忽略迟到点击，原生 deferral 只完成一次。
8. 日志仅记录 origin、资源、决策、原因和耗时，不记录完整 URL 查询参数或音频内容。

不预先弹出授权，不在加载 URL 时直接请求系统麦克风。用户在网页点击录音后，网页调用 `navigator.mediaDevices.getUserMedia({audio: true, video: false})`，再进入宿主授权流程。

## 交互流程

```mermaid
flowchart TD
  A[用户点击网页开始录音] --> B{安全上下文与网页策略通过?}
  B -->|否| C[网页提示 HTTPS 或 iframe 策略问题]
  B -->|是| D[WebView2 PermissionRequested]
  D --> E{请求来源与资源符合宿主策略?}
  E -->|否| F[DENY 并完成请求]
  E -->|是| G{本地已有成功授权且系统未拒绝?}
  G -->|有| H[复用决定并核对文档仍有效]
  G -->|无| I[宿主显示来源和麦克风授权框]
  I --> J{用户允许且文档仍有效?}
  J -->|否| F
  J -->|是| K[返回 GRANT]
  H --> L{会话允许且文档有效?}
  L -->|是| K
  L -->|否| F
  K --> M{Windows 与设备允许录音?}
  M -->|是| N[网页获得 MediaStream 并显示录音状态]
  M -->|否| O[网页分类提示设置或设备问题]
```

## Windows 插件与后续扩展契约

当前已接入 UI 并由 Windows 当前用户注册表持久化成功站点授权；Runtime 能力协商和权限重置 UI 仍是后续扩展项，COM 引用和空回复修复已落实：

- `ICoreWebView2PermissionRequestedEventArgs3.SavesInProfile = FALSE`，让允许/拒绝由会话缓存管理；对不支持该接口的 Runtime 返回明确的能力缺失，不把永久授权伪装为会话授权。对已有 profile 决策还要核对、重置相关站点权限，不能假定新回调总会触发。
- 现有回调异步捕获裸 `args`，应改为强 COM 引用；加入 WebView 生存期保护、导航 generation 与一次性完成封装。销毁/迟到回包仍需安全释放并完成 deferral，不能访问已释放的 `this`。
- 可增加 `IsUserInitiated` 元数据供诊断，但它不等于用户同意，也不能代替授权框；不能自行断言现有 Dart API 已提供这一字段。
- Windows 隐私入口为 `ms-settings:privacy-microphone`，仅在用户主动点击“打开系统麦克风设置”时通过宿主打开。Win32 桌面应用使用系统的桌面应用访问开关，不套用 Android RECORD_AUDIO 的运行时申请流程。

后续扩展 macOS 需另加 Info.plist 使用说明、沙盒 audio-input entitlement（适用时）与系统 TCC 授权；Android 需 manifest + RECORD_AUDIO 运行时授权 + WebView 网站授权。当前仓库没有这些宿主，不将这些方案标记为已实现。

## 网页失败反馈与验收

| 现象 | 建议排查/反馈 |
| --- | --- |
| isSecureContext=false / mediaDevices 不存在 | 检查 HTTPS、证书、iframe 上下文；局域网 HTTP 迁移 HTTPS |
| NotAllowedError | 结合宿主日志检查网站拒绝、系统隐私及 Permissions-Policy；不能仅凭错误名认定用户拒绝 |
| NotFoundError | 未检测到满足约束的麦克风，检查设备与选择 |
| NotReadableError | 设备、驱动或占用等读取失败，释放占用后重试 |
| OverconstrainedError | 降低 deviceId / 采样率等约束 |

权限实施验收：首次允许、拒绝、取消、超时；同源刷新；端口/协议/主机变更；跨源 iframe；两个独立窗口；弹框时导航或关闭；系统开关关闭；无设备与设备占用；重置授权后已有音轨终止。先用有效 HTTPS 和最小 audio:true 页面排除网站约束，再测试业务页面。

## 本次刷新实现

Windows 普通刷新使用 **F5 / Ctrl+R**。原生 WebView 焦点沿用 WebView2 自带浏览器加速键刷新当前文档；Flutter 焦点及错误遮罩下由 `AssetWebView` 的 Focus 处理，每次调用当前控制器 `getUrl()`，再 `loadUrl(URLRequest(url: currentUrl))`。地址来自当前窗口的浏览器实例，包含路径、查询参数和 hash，不重新读取启动 URL；当前 URL 为空或 about:blank 时不回退打开首页。

Flutter 路径同步消费匹配的按键，仅首次 KeyDown 发起刷新，按住重复事件不反复调用；额外 Shift/Alt/Meta 不匹配。未添加 DOM keydown 监听，避免与浏览器默认刷新重复。两条路径均在实际 onLoadStart 时才使旧 WebBridgeSession 失效，新的成功加载重建会话。取消导航或刷新命令失败时，保留现有会话与页面；加载失败的遮罩也等实际导航开始再移除。

该约定是按当前 URL 加载当前文档，会重建页面 JS 环境。它不能自动保留未保存的组件、输入或录音状态；如需保留这些状态，需要另由网页提供数据刷新接口。当前地址若对应 POST 提交结果，显式 loadUrl 为 GET，不保证保留原 POST body。

此功能限当前页面所在窗口，不注册后台全局热键。Ctrl+F5 / Ctrl+Shift+R 的强制刷新保留浏览器原生行为，Flutter 兜底只实现普通刷新。macOS 常规为 Command+R，但当前无 macOS 宿主实现。

验证包括平台通道测试中的 F5、Ctrl+R、重复按键抑制、不匹配组合、旧会话失效及加载失败后刷新。真实 WebView 焦点、物理按键及多窗口行为仍需 Windows 实机验收；模拟平台通道不能代替该项。

2026-11-11 本轮结果：`flutter analyze --no-pub` 无问题；`apps/desktop` 下 `flutter test --no-pub` 共 19 项全部通过，包含上述刷新场景。未进行本轮 Windows 原生窗口实机验收。

### 当前 URL 刷新修正的排查结论

原调用链是 Focus → controller.reload → WebView2.Reload，源码未发现快捷键重新打开初始 URL 或重建 WebView 的路径，不能将“回到首页”归因为已证实的初始 URL 调用。此前测试只计数 reload，没有覆盖页面路由变化。现按明确需求改为 getUrl → loadUrl(currentUrl)，每次按键都重新读取浏览器地址，并验证启动地址与当前地址不同、连续改变路由（含查询和 hash）后的刷新，以及只创建一个 WebView。

同时确认并修复宿主的会话生命周期问题：原先按键立即 reset，即使导航取消或命令失败也会清空正常页面的桥接会话。现改为等待 onLoadStart，并覆盖取消/失败后仍能调用页面 JS、旧会话仅在实际导航后失效、错误遮罩时序和无 URL 时不打开启动页的回归测试。未在实机重现此前反馈的首页跳转，网站自身的启动路由、登录跳转及服务器重定向仍可能影响最终显示地址。

## 官方依据

- [Windows DeviceAccessInformation 设备访问状态](https://learn.microsoft.com/en-us/uwp/api/windows.devices.enumeration.deviceaccessinformation)
- [Windows 麦克风隐私设置 URI](https://learn.microsoft.com/windows/uwp/launch-resume/launch-settings-app)

- [WebView2 权限事件与请求来源、用户手势、异步 deferral](https://learn.microsoft.com/en-us/microsoft-edge/webview2/reference/win32/icorewebview2permissionrequestedeventargs)
- [WebView2 权限是否保存到 profile](https://learn.microsoft.com/en-us/microsoft-edge/webview2/reference/win32/icorewebview2permissionrequestedeventargs3)
- [getUserMedia 规范：安全上下文、权限与异常](https://www.w3.org/TR/mediacapture-streams/)
- [Windows 麦克风隐私开关](https://support.microsoft.com/en-us/windows/privacy/turn-on-app-permissions-for-your-microphone-in-windows)
- [WebView2 浏览器加速键：Ctrl+R 和 F5](https://learn.microsoft.com/en-us/dotnet/api/microsoft.web.webview2.core.corewebview2settings.arebrowseracceleratorkeysenabled?view=webview2-dotnet-1.0.3595.46)
