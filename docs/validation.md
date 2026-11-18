# 验证记录

## 2026-11-18 强制重启后的更新下载恢复

修复持久化 operationId 命中后只返回暂停快照、同一签名发布无法恢复的问题；按实际分片重新计算进度，并在桥接受理后立即推送当前任务。独立目录 C:/si-up-resume 验证：40 项模块测试、6 项桥接测试与相关静态分析通过。真实下载子进程在获得分片后强制终止，重启用原操作 ID 发出 Range: bytes=10-，最终文件内容一致，并完成模拟安装交接。未修改用户现有更新缓存，未构建安装包或执行真实覆盖安装。详细根因和复测步骤见[下载恢复排查记录](update-resume-investigation.md)。

提交前再次复跑 40 项模块测试与 6 项桥接测试，并执行 Web 更新客户端和 Debug assets 更新面板协议检查，全部通过。同步修订更新方案的正常交接顺序、暂停恢复状态流转及 operationId 重放规则。

## 2026-11-09 初始验证

日期：2026-11-09。Windows 11 ARM64；Flutter 3.47.8 / Dart 3.13.7；本地运行目录 C:\si。

| 检查 | 结果 |
| --- | --- |
| 静态分析 | 无问题 |
| 协议与命名注册表测试 | 10 项通过：命名隔离、同名方法、回调、校验、动态注册、解绑、超时、错误与关闭 |
| 本地 HTTP 静态服务测试 | 3 项通过 |
| 业务桥接测试 | 2 项通过：方法组隔离、窗口参数、空数据和错误参数无副作用 |
| 日志核心与查看页测试 | 3 项通过：有界写队列、序列化快照、顺序/失败隔离、增量读取、搜索及清空显示 |
| 开发页 widget 测试 | 2 项通过 |
| JS SDK 模拟及语法检查 | 通过；含不同 handler 的返回和事件隔离 |
| Windows ARM64 Debug 构建 | 通过，已恢复普通开发启动模式 |
| Windows ARM64 Release 构建 | 通过 |
| Windows 真实多 handler | 通过；默认、windowBridge、logBridge、echoBridge 及动态 smokeRuntime |
| Flutter → JS / JS → Flutter / 事件 | 两个业务窗口各自报告 passed=true，端点隔离检查通过 |
| 跨窗口日志及单例查看窗口 | 通过；真实 windowId、中文 JSON 日志历史、重复打开同一 HWND |
| 三窗口主窗口关闭/托盘唤回 | 通过；副窗口与日志窗口显示、位置、置顶保持不变 |
| 最终显式退出 | 退出码 0 |

统一检查：dart run tool/check.dart。共 20 项 Dart/widget 测试。

完整原生回归命令：
```powershell
cd apps/desktop
flutter build windows --debug --dart-define=WINDOW_SMOKE_TEST=true --dart-define=LOG_SMOKE_TEST=true
cd ../..
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tool/test_windows_tray.ps1 -MinimumWindows 3 -ExpectedBridgeWindows 2 -VerifyWindowBridge -VerifyLogWindow -VerifyHandlers
```

最新报告：本地 apps/desktop/build/tray-smoke-b5889b2259d64eb292629e9a20070e61.json。windowsBefore=3、mainHiddenOtherWindowsUnchanged=true、trayIconPresent=true、sameWindowsRestored=true。stdout 同时包含两个 WINDOW_SMOKE_TEST、两个 HANDLER_SMOKE_TEST、LOG_SMOKE_TEST_MAIN 和 LOG_SMOKE_TEST_VIEWER 成功报告；异常输出独立保存为 .err.log。

动态注册测试在真实控制器上添加/移除 addJavaScriptHandler，未重载 HTML。事件测试分别发送到 logBridge 和 windowBridge，默认端点事件计数保持 0。

托盘检查使用真实 HWND、Shell_NotifyIconGetRect 与系统关闭/通知消息，未模拟鼠标实际点击通知区域。右键菜单、Explorer 重启、系统关机和跨机器安装尚需人工验收。

当前保留 Windows WebView 插件本地生命周期补丁和原始许可证。第三方 CMake CMP0175 为非阻塞开发者警告。日志仅驻留本次进程内，测试 stdout/stderr 文件属于验证产物，不代表启用了业务日志磁盘持久化。

参见 architecture.md、bridge.md、logging.md、windows.md、web-server.md。

## 组件化优化复核（2026-11-09）

源码位于共享盘，Windows 构建使用独立目录 C:\si-opt-1109；未覆盖原 C:\si 调试工作目录。SDK 为 Flutter 3.47.8 / Dart 3.13.7。

| 检查 | 结果 |
| --- | --- |
| dart run tool/check.dart | 通过，静态分析无问题 |
| Dart / Widget | 32 项通过：协议 13、HTTP 5、业务 2、日志 6、宿主及会话 6 |
| JS 模拟与三个脚本语法检查 | 全部通过 |
| WebBridgeSession | 导航后旧发送失效、key/data 数据保真 |
| LogBuffer | 容量、快照、重复序号、搜索、级别及清空后游标保留 |
| Windows ARM64 Debug | 重构后构建通过 |
| Windows ARM64 Release | 重构后构建通过，未启用 smoke 编译参数 |
| 重构后三窗口回归 | 通过，进程退出码 0 |

重构后报告：C:\si-opt-1109\apps\desktop\build\tray-smoke-807c3fb36b8c402aa389d318880fa169.json。windowsBefore=3，mainHiddenOtherWindowsUnchanged、trayIconPresent、sameWindowsRestored 和 passed 均为 true。两个业务窗口的创建参数、双向调用、动态 handler 与事件隔离全部通过；跨窗口日志和单例查看窗口通过。

初期回归曾出现额外窗口导致状态断言失败，以及一次状态断言通过但退出超过 30 秒。后续完整回归通过；保留失败报告和日志以便跟踪，不能把单次成功解释为此前退出超时已被证明根治。验收脚本仍保持 30 秒限制，超时会输出原生报告和诊断路径，所有 *_SMOKE_TEST_FAILED 都会纳入失败判断。

本轮未测量 CPU/内存性能指标，改进结论限于减少空轮询重建、缓存搜索文本和更明确的组件边界。跨机器安装、实际托盘菜单和 Explorer 重启仍需人工验收。

## 多窗口关闭与共享盘启动修复（2026-11-09）

根因分析及归因限制见 [关闭排查](window-close-investigation.md)。修复纹理异步注销、迟到桥接响应和宿主 OnDestroy 重入的生命周期缺陷；没有获取到本次用户异常的 crash dump，不把代码缺陷分析等同于已重现该次崩溃。

- 统一检查通过：32 项测试、静态分析和 JS 检查。
- 最终 pending RPC 回归连续三次通过，每次同时关闭两窗、立即重建，四轮共 8 个子 engine；总计 24 个子 engine，三次进程退出码均为 0。
- 报告前缀位于 C:\si-opt-1109\apps\desktop\build：lifecycle-smoke-87d1e01eb44f4e2ab1ad4fbec68476b9、lifecycle-smoke-b5ad78208b9e4aa8aa3c01a83c06c85b、lifecycle-smoke-3f1153098c48436aafa6bc84e6b8d783；各有 .out.log / .err.log。
- C:\si 本地插件符号链接创建通过，清理旧构建缓存后普通 Debug 构建通过，未使用 smoke 参数。
- run_windows.ps1、prepare_windows_debug.ps1、test_windows_lifecycle.ps1 通过 PowerShell 解析；准备脚本对 X:\si-test 的网络目标在复制前拒绝。
- 同步前的 C:\si 源码已保存到 C:\si-before-sync-20261109-180532，源端 Git 不包含本地构建缓存。
- 最终 Windows ARM64 Release 构建通过，未启用 smoke 编译参数；Debug 控制入口不编入 Release。
- 原有三窗口/日志/handler/托盘综合回归通过，退出码 0。报告：C:\si-opt-1109\apps\desktop\build\tray-smoke-b105e72454994b4ca7c98e532132e5cd.json，所有原生状态断言为 true，两个业务窗口的 JS 报告均通过。

GPU 路径已实际构建和运行；保留的旧 pixel-buffer 路径未实机测试。初始未修复代码的一次 8 窗串行关闭回归也曾通过，说明测试未建立稳定的旧版崩溃重现；后续若仍断连，需要结合完整 stdout/stderr 与异常模块/退出码继续归因。



## 2026-11-10 通信重建验证

- Flutter 主动发送改为 receiveFlutter CustomEvent，detail 为 key/data；JS 调用通过 addJavaScriptHandler。旧 Flutter→JS RPC 和端点事件已删除。
- flutter analyze --no-pub：通过。
- web_bridge Dart 测试、web_server 测试、interpretation 测试和 JS bridge 测试：通过。
- WebView sender 及平台通道模拟测试：2 项通过，包括实际 evaluateJavascript 脚本格式、嵌套 JSON、导航失效和加载失败行为。
- 完整检查未全部通过：logging 测试的 ink_sparkle shader runtime stages 版本不兼容；desktop developer_start 测试因 auto_route 引用本机 Flutter 未提供的 scrollCacheExtent 编译失败。
- Windows WebView2 实机与托盘集成本轮未运行。旧版 RPC 验收记录仅供历史参考；新 smoke 使用 receiveFlutter 和原生 handler 回传报告。

## 2026-11-10 主窗口关闭确认

本次验证使用独立本地目录 C:\si-close-1110，源码修改位于共享工作区，未替换 C:\si 中正在运行的应用。

- 静态分析通过；桌面端 13 项测试通过，其中新增 5 项覆盖重复请求、Esc 取消、三个按钮、只记忆托盘选择、小窗口布局和模态遮罩。
- Windows ARM64 Debug 构建通过。实机验证启动页 Alt+F4 弹窗、默认回车取消、业务 WebView 上标题栏关闭、重复关闭不叠加弹窗，以及退出按钮结束测试进程。
- 三窗口原生托盘回归通过：主窗口隐藏、副窗口状态不变、原 HWND 恢复、托盘图标存在，退出码 0；两个业务窗口的 JS 参数、handler 隔离及日志窗口检查均通过。确认框由 Debug 专用应答器在首帧后选择最小化，脚本同时要求 TRAY_CLOSE_CONFIRMATION_SMOKE_TEST 标记。
- 成功报告：C:\si-close-1110\apps\desktop\build\tray-smoke-8ab22bf5ce924b728f84dcf31d28d4f6.json。首次报告 tray-smoke-246b502bbeb240488150aec79e5f34f2.json 在准备时限内仅枚举到 2 个窗口，未进入隐藏检查；保留失败记录，未放宽测试断言，重试通过。
- “不再询问”限定本次进程，只在托盘隐藏成功后记忆；系统关机和托盘显式退出保持现有流程。Explorer 故障和跨机器安装未新增实机验证。

## 2026-11-10 Windows x64 发布构建与 exe 启动

独立构建目录为 `C:\si-x64`，使用官方 Flutter 3.47.8 x64 / Dart 3.13.7 SDK、Visual Studio Build Tools 2022 和 Windows SDK 10.0.26100.0。SDK 归档通过官方发布清单的 SHA-256 校验；Dart 报告 `windows_x64`。宿主机器为 Windows 11 ARM64，x64 工具与应用通过系统模拟运行。

| 检查 | 结果 |
| --- | --- |
| `dart run tool/check.dart`（x64 SDK） | 静态分析无问题；63 项 Dart/Widget 测试、JS 测试及语法检查全部通过 |
| `flutter build windows --release --no-pub` | 成功生成 x64 `simultaneous_interpreter.exe` |
| JNI 配置修改后的 ARM64 Release 回归 | 构建通过 |
| `tool/package_windows.ps1 -Architecture x64 -PortableOnly -SkipBuild` | 成功生成 ZIP 与 SHA-256 文件 |
| `tool/test_windows_webview_callback.ps1 -Workspace C:/si-x64 -Architecture x64` | null、显式 null、JSON 和 NotImplemented 原生回调回归通过 |
| 解压后的架构校验 | 14 个 exe/DLL 均为 PE x64（0x8664），`data/app.so` 为 ELF x86-64（62） |
| 解压后的 exe 实际启动 | 工作台和 WebView 桥接页面正常显示，观察到调用结果；测试窗口保留供用户操作 |

便携包：`C:\si-x64\dist\windows\simultaneous-interpreter-0.1.0+1-windows-x64-portable.zip`，SHA-256 为 `c2d0049e4d361e52dd56e905261e5c8e22b3f34f4b54fa1577ee637e40ae4406`。实际启动文件位于 `C:\si-x64\build\verify-x64-20261110\simultaneous-interpreter-0.1.0+1-windows-x64\simultaneous_interpreter.exe`，架构校验明细位于 `C:\si-x64\build\x64-pe-verification.json`。

修正了构建配置中的两个问题：将 SDK 基线从缺少当前 auto_route 所需接口的 3.41.4 升至已验证的 3.47.8；Windows CMake 禁用 JNI 探测，避免 Android WebView 的传递依赖链接本机不同架构的 JDK。Windows 使用 WebView2，不需要 JVM。另修正 ARM64 CI 的 SDK 初始化：下载官方 x64 Windows 归档后，通过 Flutter 自带脚本初始化 ARM64 Dart，并对 ABI 做断言；缓存按目标架构隔离。

本次未在实体 Intel/AMD 机器上运行，未执行 GitHub Actions，也未编译 Inno Setup 安装器。上述成功结论适用于应用 exe 和便携包。

## 2026-11-10 统一 Windows 安装器配置

新增 `tool/package_windows_universal.ps1`，将同版本 x64 / ARM64 便携包合入 Inno Setup 安装器。安装脚本按系统 `IsArm64` 选择文件，快捷方式和安装后启动均指向对应的 `bin/x64` 或 `bin/arm64`；ARM64 分支要求 Windows 11。CI 增加依赖双架构构建成功的合并任务。

- Windows PowerShell 5 的 `-ValidateOnly` 已使用现有两个 0.1.0+1 便携包通过；核对 exe 版本、两组各 14 个 PE 文件、两份 ELF AOT 快照及必需资源。输入清单保存到 `dist/windows/simultaneous-interpreter-0.1.0+1-windows-universal.inputs.json`。
- 互换两个架构的输入包，脚本拒绝；在 x64 测试 ZIP 内将引擎 DLL 的 PE 架构改成 ARM64，脚本也正确拒绝。测试只修改临时副本，原始产物未改动。
- 本机未安装 Inno Setup，尚未实际编译或运行统一 setup.exe；CI 合并任务也尚未在线执行。输入验证使用此前构建的产物，不代表当前新增业务源码已重新构建。

## 2026-11-11 exe 安装器打包复验

实际执行了统一打包入口（未使用 `-ValidateOnly`），输入为此前验证过的 x64 / ARM64 0.1.0+1 便携包。两份 ZIP 的 SHA-256 与各自校验文件一致；打包入口通过 exe 版本、两组各 14 个 PE 文件、ELF AOT 快照和必需资源检查。两个打包脚本的 PowerShell 语法检查通过。

随后脚本因找不到 Inno Setup 编译器而退出（退出码 1），没有生成 universal setup.exe。安装 Inno Setup 6.4.3 的操作再次被自动审批拒绝，返回 `blocked by policy`。本次未实际编译安装器，也未执行安装/卸载测试；输入包来自此前构建，没有重新编译当前业务源码。最新输入校验清单位于 `dist/windows/simultaneous-interpreter-0.1.0+1-windows-universal.inputs.json`。

## 2026-11-11 打包启动 URL

### Release 调试栏隐藏（后续验证）

`InterpretationPage` 在 `kReleaseMode` 下不创建顶部 AppBar 和底部调试状态栏，因此“同传工作台”、调试按钮和“尚未调用 JS”等文本不再占用 WebView 内容区域。Debug 保留调试界面，悬浮模式的隐藏行为继续生效。

该页面静态分析通过，Debug 工具栏相关的 3 项测试通过；x64 / ARM64 Release 均已重新构建，随后统一安装器编译成功，并保留 `http://192.168.0.15:8081/interpreter` 启动 URL。最新安装器大小 22,251,493 字节，SHA-256 为 `32bb78991b9edf3e70491f8f96700791bb600fd0e82163d582a1defafd822332`。本轮未执行安装及界面自动化验收。

### URL 配置初次验证

两个打包入口新增 `-StartupUrl`，将 URL 写入 exe 同目录的 UTF-8 `startup.json`。应用默认启动时读取配置，存在有效 URL 则使用现有远程页面初始化流程，否则启动本地静态服务加载内置 HTML；显式选择 HTML 目录优先。统一合并会为两个架构重写配置，不传参数时清空此前 URL，防止继承旧包设置。

- 新增配置读取测试，加上已有 URL 解析及启动页测试，共 9 项通过；静态分析通过。PowerShell 已验证默认值、包含查询参数/中文/锚点的 URL 序列化，以及无效 URL 拦截。
- 当前源码已分别在 `C:\si`（ARM64）和 `C:\si-x64`（x64）重新生成代码并完成 Release 构建，两份新便携包均携带 `http://192.168.0.15:8081/interpreter`。
- Inno Setup 7.1.1 编译统一安装器成功。两种架构的暂存配置已核对；省略 URL 的独立合并校验也通过，两份配置均恢复 null。生成 exe 为 `dist/windows/simultaneous-interpreter-0.1.0+1-windows-universal-setup.exe`，大小 22,257,003 字节，SHA-256 为 `630aa8e90b47fb3972d3bebcb0dea3928b93f6d34a22e28689b401fff85cd839`。
- 本次运行新安装器进行测试安装的操作被自动审批拒绝（`blocked by policy`），未完成这份新安装器的安装/卸载验收。目标 URL 经普通请求和直连请求均超时，因此不能声称目标页面内容已成功加载。手动 GitHub Actions 可使用 `startup_url` 输入，在线 CI 本轮未执行。

## 2026-11-11 normal 状态恢复与 floating 默认缩放

进入 floating 前按窗口保存最新 WINDOWPLACEMENT、普通窗口样式和扩展样式；重复 floating 调整不会覆盖快照。floating → normal 先还原位置、尺寸、最大化状态、标题栏、缩放边框及原置顶状态，再应用显式指定的宽高或缩放策略；normal → normal 仅调整传入字段。mode/width/height/resizable 全部可选，空对象不改变窗口；省略模式保持当前模式，省略宽高保持对应尺寸，省略缩放策略保持现状（首次进入 floating 默认允许）。floating 默认保留 WS_THICKFRAME，只有显式 resizable:false 才禁用边缘缩放，位置拖动不受该参数影响。demo 增加默认勾选的缩放控制。

- 原生回归 `tool/test_windows_normal_restore.ps1` 通过，直接编译生产 window_presentation.cpp 并创建真实 HWND，覆盖普通窗口位置/尺寸、最新 normal 尺寸、连续 floating 调整、HTRIGHT/HTCAPTION 命中、置顶恢复、最大化/还原和最小化/还原。
- JS 参数链路测试 2 项通过，覆盖默认 resizable:true、显式 false、非法类型和失败时不发布模式变更；相关 Dart 静态分析无问题。现有 JS 桥接、拖动回归及 app.js 语法检查通过。
- C:\si Windows ARM64 Debug 编译成功；完整 JS → Flutter → Win32 模式切换回归通过，报告 `WINDOW_PRESENTATION_SMOKE_TEST: {"passed":true,"switches":6}`，进程退出码 0。日志位于 `C:\si\apps\desktop\build\presentation-smoke-11e484b056794aeda8ff87373a602d54.out.log`。
- 本次未重新打包安装器，未替换当前已安装应用。普通窗口快照仅在当前窗口生命周期内保存，不跨应用重启持久化。

### 可选参数最终版本验证

`mode/width/height/resizable` 均改为可选，原生窗口返回实际模式后再更新 Flutter 工具栏。部分尺寸更新不会重置置顶或缩放策略；normal 恢复后再覆盖显式尺寸。demo 留空字段不发送。

- 参数测试 3 项、Dart 静态分析、JS 桥接/拖动回归、demo 字段省略模拟验证及 app.js 语法检查通过。真实 HWND 原生回归覆盖空对象、mode-only、width-only、resizable-only、尺寸更新保留非置顶、缩放限制保留及显式恢复高度，通过。
- 最终使用独立目录 `C:\si-options-1111` 编译 ARM64 Debug 并通过完整 WebView 回归，`WINDOW_PRESENTATION_SMOKE_TEST: {"passed":true,"switches":6}`，退出码 0。新增部分参数断言与原有模式切换断言均通过。
- 成功日志：`C:\si-options-1111\apps\desktop\build\presentation-smoke-15e9064ea4bf4eeebca571e1be457d0f.out.log`。此前共享 `C:\si` 构建目录的混用运行曾出现位置断言失败及初始化超时；该目录中同时存在被另一轮运行打开的业务网页程序，不作为最终验证依据。保留失败记录，未放宽断言。
- 安装版应用及安装器未替换。独立 Debug 构建带测试开关，会自动验证后退出。

## 2026-11-11 changeLang 数组参数

新增直接 `changeLang` handler 和 interpreterBridge 的同名 key/data 方法，共用 LocaleSettings 切换逻辑。原生参数列表 ['en'] 和显式语言数组 [['en']] 均安全读取第一项，忽略后续项；SDK data 为 ['en']。空列表、null、非法首项和不支持的语言报错且不修改当前语言。保留 bootstrap 的 useDeviceLocale 默认行为，system 恢复跟随设备；中文/英文按当前现有翻译刷新，不跨重启持久化。

在独立目录 C:\si-language-1111 完成 Workspace 和 Demo 注解生成，相关 11 项测试通过；其中语言测试覆盖中英文、语言代码别名、空数组与嵌套空数组、无效首项不向后查找、设备语言默认与不支持设备语言回退、key/data 错误和可见 Widget 翻译切换。Demo 页面测试额外验证真实注册的直接 handler 通过 ['en'] / [['zh-CN']] 切换工作台标题，复测 3 项通过。5 个手写 Dart 文件静态分析无问题；JS 语法、现有桥接与拖动回归通过。生成文件单独分析仍有生成器既有 unnecessary_this 提示；未改生成器。

本次未重新编译安装器或替换安装版应用。

## 2026-11-11 floating 默认固定尺寸、深色主题与缩放负载修复

首次 normal → floating 省略 resizable 时默认为 false；已在 floating 中时省略则保留当前策略，显式 true 可以开启缩放。normal 恢复行为保留。主应用所有 MaterialApp 分支和日志窗口设置 Brightness.dark，Windows 原生标题栏同步深色。网页自身主题由网页决定。

确认并修复的额外负载：

- Flutter 尺寸通知原先可在上一个异步 setSize 未完成时继续发送所有中间尺寸。现仅保留一个在途调用，后续布局覆盖待处理尺寸，确保最后尺寸应用。
- GPU 纹理桥原先每次 Flutter 读取纹理都重复 CopyResource + Flush 同一张 last_frame_。现只在新捕获帧到达或纹理重建后复制，其他读取复用现有 GPU 表面，保留原描述符 AddRef/release 和互斥保护。
- WM_SIZE 原先 MoveWindow(..., TRUE) 强制同步子窗口绘制，现不强制 UpdateWindow，让 Flutter 按自身帧调度绘制。

验证使用独立本地目录 C:\si-resize-dark-1111：

- 100 次连续尺寸变化且首个原生调用阻塞，实际只发送 2 次 setSize（首个和最终），最终为 400×240；100 次点击不触发多余尺寸调用。2 项性能回归通过。
- 开发启动页 4 项测试通过，包含深色主题在启动页和错误页的断言。相关 4 个 Dart 文件静态分析无问题；JS 桥接、拖动、语法回归通过。
- 原生 HWND 模式测试通过，覆盖 floating 默认不可缩放、显式启用和关闭、normal 恢复和系统操作；弹窗宿主坐标 24 项检查通过。
- ARM64 Debug 编译与真实 JS → Flutter → Win32 回归通过：WINDOW_PRESENTATION_SMOKE_TEST 为 passed:true / switches:6，退出码 0。日志：C:\si-resize-dark-1111\apps\desktop\build\presentation-smoke-3ce0e8fdbf464d03b86d37381a3b926d.out.log。

上述验证确认消除请求积压和重复 GPU 工作，未采集真实鼠标拖拽的帧率或延迟分位数，不能据此给出主观流畅度提升比例。未重新打包或替换安装版应用。

## 2026-11-11 启动与悬浮定位、可选 x/y

主窗口在创建 Flutter 引擎前完成启动定位：鼠标所在显示器工作区水平居中，纵向取剩余空间的 40%，1280×720 默认外框按 DPI 缩放，工作区较小时缩小以保留 24 逻辑像素边距。副窗口不应用主窗口定位策略，已有窗口托盘恢复保持位置。

normal → floating 保存原 WINDOWPLACEMENT 后按当前显示器工作区右上角定位，顶部和右侧间距各 24 逻辑像素；只有进入模式时自动锚定。新增可选 x/y（虚拟桌面物理像素整数，-32768～32767），显式参数覆盖自动/缓存位置；只传某一轴则只覆盖该轴。floating → normal 先恢复位置、尺寸、最大化及样式，再应用显式 x/y/宽高，显式几何请求会退出最大化。越界/非法参数在改变状态前拒绝；屏幕外位置调整到最近工作区。跨屏 DPI 变化后再次计算客户区尺寸，避免物理/逻辑像素混用。

- 原生生产代码回归通过：真实 HWND 验证右上角间距、启动定位、x-only/y-only 缓存覆盖、floating 内尺寸调整不重新锚定、最大化恢复后的显式位置、非法坐标不改变状态。纯几何测试覆盖工作区顶部偏移、负屏幕原点及 100/125/150/200% DPI，超大启动窗口可见性保护。
- 参数链路测试 3 项通过，包括 x/y 保留省略值、负数/零及 null/非整数/越界拒绝；相关 Dart 静态分析无问题。demo 模拟确认空字段不发送、支持 x-only；JS 语法、桥接和拖动回归通过。
- 独立目录 C:\si-position-1111 ARM64 Debug 构建成功。完整 WebView → Flutter → Win32 回归 passed:true / switches:6，退出码 0，包含缓存位置恢复、显式 x 覆盖及 y-only 更新断言。成功日志：C:\si-position-1111\apps\desktop\build\presentation-smoke-0159a1b4b8674db78b9755cfc8506ba1.out.log。
- 未在实际混合 DPI 多显示器上新增实机验证；相关坐标/DPI 分支有原生计算测试。安装版和安装器未替换。

## 2026-11-11 悬浮右上角真实位置自动化复核

此前实际运行实例为 C:\si\apps\desktop\build\windows\arm64\runner\Debug\simultaneous_interpreter.exe（15:35 构建），与此前独立定位验证 EXE（16:12 构建）哈希不同；该运行窗口的 Computer Use 截图位置为 x=1449,y=125,width=360,height=297，确实不位于目标上边距。随后该实例已关闭，未对用户进程执行强制重启。

补充 Debug 原生窗口诊断数据（实际 HWND DPI 和所属显示器工作区），并增强真实 WebView 测试：从 normal 进入 floating 后，立即、延迟150ms和再延迟500ms读取实际位置，要求顶部和右侧间距均等于 round(24*dpi/96)，容差1物理像素。定位函数本身未因本次复核修改。

独立目录 C:\si-floating-verify-1111 构建并通过完整自动化，退出码0。实际工作区为(0,0)-(1873,964)，DPI=96；360×360窗口位置为(1489,24)，6个采样点的topGap/rightGap均为24。成功日志：C:\si-floating-verify-1111\apps\desktop\build\presentation-smoke-faf039e4920b4b37891ee2f81db1214d.out.log；结构化报告：C:\si-floating-verify-1111\apps\desktop\build\floating-corner-verification.json。测试覆盖原先置顶开/关两种状态，连续模式切换6次。

结论：最新原生实现的真实位置满足24逻辑像素约定，当前实测异常首先应排除旧EXE未更新。C++修改需要完整重新编译和退出重启，Dart热重载无法替换已运行原生EXE。显式传入x/y仍按协议覆盖自动定位；仅在normal→floating时自动锚定，已floating后再次改变宽度不会重新锚定。上述结果针对当前96DPI显示器，不能替代混合DPI多屏实机验证。

## 2026-11-11 normal 强制恢复全部窗口操作

按最终需求 normal 强制 resizable:true，业务 payload 中携带 resizable:false 不再移除 normal 的 WS_THICKFRAME。normal 样式统一包含 WS_OVERLAPPEDWINDOW 并移除 WS_POPUP，确保标题栏、系统菜单、缩放边框、最小化/最大化/关闭按钮；存在遗留缺失样式时也可修复。resizable 只影响 floating。normal 下仅传 resizable:false 是几何 no-op，不退出最大化。

参数场景分析：{mode:'normal'} 无需重传宽高/坐标，使用进入 floating 前的 WINDOWPLACEMENT；省略 mode 保持当前模式，并非自动恢复 normal；显式宽高/坐标会覆盖缓存对应字段。demo 新增“恢复普通窗口（使用缓存）”按钮，只发送 mode，避免表单残留的 floating 宽高覆盖缓存。

- 原生 HWND 回归通过：返回 normal 带false仍恢复完整样式和边缘命中、位置尺寸与置顶；normal 再传false保持几何和最大化；修复人工移除标题栏/系统菜单/缩放及min/max按钮的遗留 normal 窗口。关闭菜单处于启用状态，最小化/最大化/还原功能通过原有原生检查。
- 参数与关闭确认 10 项测试通过，相关 Dart 静态分析无问题；demo 模拟证实恢复按钮忽略表单残留尺寸，JS 桥接、拖动和语法检查通过。
- 独立目录 C:\si-normal-restore-1111 ARM64 Debug 构建成功；真实 WebView 回归连续切换6次passed:true，返回 normal 特意传 resizable:false，以及normal下不传mode再传false，均断言 resizable:true、titleBarVisible:true及缓存几何恢复，进程退出码0；6次右上角延迟采样仍为24px。报告：C:\si-normal-restore-1111\apps\desktop\build\presentation-smoke-3de366d1ba0f42c38c1eb8a91fa89e80.out.log。

未替换安装版或其他聊天的运行实例。原生C++修复需完整重新编译并退出旧进程后运行新EXE，Dart热重载不能生效。

### 宽高逐字段恢复确认

normal 默认允许缩放；从 floating 返回时，width/height 缺省使用进入悬浮前缓存的对应维度，显式提供哪个就覆盖哪个。新增真实 HWND 连续回归：缓存900×600，悬浮360×240后仅传width:800返回800×600；再悬浮后仅传height:510返回800×510；同时传760×460返回760×460；再悬浮后均不传则恢复760×460。所有断言通过，normal边缘缩放命中保持可用。

已生成普通 Debug 复测构建（无自动测试退出开关）：C:\si-normal-restore-1111\apps\desktop\build\windows\arm64\runner\Debug\simultaneous_interpreter.exe。

## 2026-11-11 normal/floating 反复切换网页高度递减

根因：日志683→591→499→407、510→418→326→234→142均每轮减少92，normal中的Flutter工具栏/底部状态区在当前布局合计占92逻辑像素。业务网页保存window.innerHeight后作为normal height回传，旧JS桥接直接把它当整个Win32客户区高度，Scaffold再次从中扣除工具栏和状态区，形成反馈递减。之前只验证clientHeight的测试未覆盖这个真实网页往返流程。

修复：JS interpreterSetWindowSize的显式宽高统一作为网页视口逻辑尺寸，InterpretationPage动态测量工作台与WebView布局差值，转换为原生客户区尺寸；切换后重测实际布局，必要时修正，避免写死92并兼容字体/换行。只补偿提供的维度，未传维度仍使用原生正常窗口缓存。请求串行执行，模式及布局应用后再返回，新增viewportWidth/viewportHeight以区别clientWidth/clientHeight。底层DesktopWindows/Win32内部尺寸仍为客户区，normal强制可缩放、完整标题栏、快照与兜底恢复均保留。

验证（独立目录C:\si-compact-normal-1111）：

- 参数及demo相关7项测试通过，相关3个Dart文件静态分析无问题，ARM64 Debug构建通过。
- 真实WebView测试每轮实际读取innerWidth/innerHeight缓存，切到360×249 floating，再传缓存返回normal，连续12轮。网页始终880×683，原生客户区始终880×775，证明92像素占用不再重复扣除；Promise返回时直接断言网页尺寸已正确。
- 按原日志933×210 normal/360×249 floating重复序列通过；949×249、1873×849、880×407、672×142的实际网页视口均精确达到请求值。normal返回始终resizable:true/titleBarVisible:true；右上角24像素延迟采样仍通过，退出码0。
- 成功日志C:\si-compact-normal-1111\apps\desktop\build\presentation-smoke-72ddc8fc8fc8425b870ef2237454b474.out.log；结构化报告C:\si-compact-normal-1111\apps\desktop\build\viewport-roundtrip-verification.json。此前单独client尺寸验证不能证明网页高度不递减，本次已将断言改为真实JS视口。

未替换安装版及其他运行实例，复测需启动新的普通Debug构建。显式JS尺寸的口径从整个客户区改为网页视口；已有使用window.innerHeight的页面无需改动。若调用方确实要操作整个原生客户区，应使用DesktopWindows内部接口，不能再混用JS视口参数。

## 2026-11-12 WebView 文档开始注入 Windows 环境标记

AssetWebView 的 initialUserScripts 新增 windows-flutter-env，仅 Platform.isWindows 时设置 window.__IS_WINDOWS_FLUTTER__ 和 window.IS_WINDOWS_FLUTTER 为 true，AT_DOCUMENT_START 注入，独立于窗口拖动脚本；本地资源与 URL 网页均使用。沿用插件的新文档注入机制支持刷新/导航。

独立目录 C:\si-web-env-1112 验证：相关2个Dart文件静态分析无问题；webview_session_test 与 demo_bridge_test 共4项通过。测试检查实际发送给Windows插件的创建参数包含环境脚本、injectionTime=0、两个布尔赋值，且没有启用拖动回调也照常注入；原有导航失效、刷新和桥接行为回归通过。本次未重新编译或替换安装版应用。


## 2026-11-13 快捷键模块

本地构建目录 C:/si-shortcuts-module，Windows ARM64，Flutter 3.47.8 / Dart 3.13.7。已通过全仓 tool/check.dart、静态分析、独立快捷键模块 13 项测试（含配置域隔离、回滚、文件恢复及 9 种语言错误提示），以及通用 JS SDK 与 Debug 模拟测试。Windows ARM64 Debug / Release 均已构建成功。最终新增权限路由测试和 SDK 测试分别复核通过。x64 构建、真实系统键盘、跨窗口运行及 1/5/30 分钟后台实机验收尚未执行，不以模拟事件代替。

## 2026-11-13 Web 配置驱动快捷键对接

本次在当前 shortcuts 模块中新增完整配置入口、原生组合键后端和 JS action 回传，业务实现见 [对接文档](interpreter-b-shortcuts-web-flutter-analysis.md)。验证基于独立本地目录 C:/si-web-shortcuts-20261113，Flutter 3.47.8 / Dart 3.13.7，Windows ARM64。

- dart run tool/check.dart 全部通过，包含全仓静态分析、桥接/生成器/服务器/业务模块回归、桌面 Widget 测试、Demo/SDK/多语言及 JS 语法检查。
- shortcuts 模块18项通过，新增5项 Web 配置与生命周期测试；桌面29项通过，包括 onLoadStop 前文档 sender 和旧文档失效。
- 使用 VS 2022 ARM64 编译 tool/web_shortcut_matcher_test.cpp 并执行通过，覆盖单键释放、双键/反向顺序、长按、纯修饰键和切换配置时已有按键。
- Windows ARM64 Debug 构建成功。显式测试构建启动真实 WebView，使用 SendInput 注入F20～F24测试键，15项检查全部通过：原样 action、长按、旧键释放/新键生效、暂停资源释放、双普通键、原生保留键失败及整批失败后旧/部分注册清理。
- 原生闭环报告的3条动作均记录 focused=false、visibility=visible，证明本轮失焦仍可投递；未证明托盘、最小化、1/5/30分钟后台或安全桌面。
- 输入暂停/恢复在真实链路中使用脚本分发 DOM 焦点事件；人工点击输入框和实际物理键盘操作仍待业务验收。首次后台 element.focus 自动化未产生焦点事件，调整测试方式后通过，没有将其记为人工焦点验收。

结构化报告：[smoke-report.json](../output/web-shortcuts-integration-20261113/smoke-report.json)。完整测试构建原始输出与报告保留于 C:/si-web-shortcuts-20261113/web-shortcut-smoke.*。复跑脚本：tool/windows/test_web_shortcuts.ps1；需要本地可写工作目录、Flutter/Visual Studio/NuGet，可传 -WorkspaceRoot C:/本地目录；-SkipBuild 仅适用于已使用测试编译标志构建的版本，并校验本次报告时间，防止复用旧成功结果。

没有构建安装包或替换安装版应用；x64、真实房间麦克风/语种服务及长时间后台不在本次自动验证范围。

普通 Debug Demo 随后使用 SKIP_DEV_PAGE=true、未开启 WEB_SHORTCUT_SMOKE_TEST 重新构建并启动，进程正常响应、页面完成 locale 同步，日志确认未执行自动注入测试；构建产物内 Demo JS 与当前工作区 SHA256 一致。可执行文件位于 C:/si-web-shortcuts-20261113/apps/desktop/build/windows/arm64/runner/Debug/simultaneous_interpreter.exe。

## 2026-11-13 打包版本控制

新增 package_version.ps1 分配本地/CI build，Release 标签或参数设置 version；打包显式传 Flutter 构建版本，SkipBuild 检查现有 exe 版本，CI version job 给两个架构提供同一身份。Windows PowerShell 5.1 自动测试通过，包含连续递增、切换 Release 不重置 build、CI 双架构/重试一致、新流水线递增、显式版本、4进程并发分配、非法版本/溢出及损坏计数文件拒绝。此轮没有安装或发布新 Release，远端打包结果以 Actions 实际状态为准。

## 2026-11-13 CI Inno Setup 预装版本兼容修复

Actions 43392922470 的 x64 与 ARM64 均在打包工具安装阶段失败：Runner 已预装 Inno Setup 6.7.1，原工作流强制 choco install --version=6.4.3，被 Chocolatey 作为降级拒绝；应用编译尚未开始，universal 被依赖失败跳过。

已将架构构建和 universal 的安装步骤统一接入 tool/windows/inno_setup.ps1：优先查找并验证现有 ISCC >=6.3，复用较新的版本；缺失或过旧时才执行不固定旧版本的 choco upgrade，再检查实际编译器并导出目录到 GITHUB_PATH。安装器输出仅写日志，不混入函数返回路径。Inno7版本资源为0时查询编译引擎 --version。

本地 Windows PowerShell 自动测试通过：复用6.7.1和7.x、不存在/过旧时安装、安装失败、安装后仍无有效编译器。真实本地 Inno7.1.1 也成功检测并复用，未安装或降级软件。测试已加入 tool/check.dart；远端最终状态需以新提交的 Actions 为准。

后续 Actions 43395364550 显示首次修复仍未识别 x64 Runner 的编译器。已补充 HKLM/HKCU、32/64位卸载注册表的安装路径与 DisplayVersion，绑定到实际存在的 ISCC 文件；EXE版本资源为0时先使用该安装记录，不再依赖 Inno6可能不支持的 --version。新增真实发现函数测试：空版本资源文件+注册版本6.7.1可识别，6.2和缺失文件拒绝；并复核本机注册安装的7.1.1通过。远端结果继续跟踪新提交。

## 2026-11-13 ARM64 MSVC14.51 协程兼容

Actions43396343921：x64完整构建、打包及产物上传成功；两个架构均已通过Inno安装和完整检查。ARM64随后在WebView插件编译阶段报STL1011，路径为Visual Studio18/MSVC14.51的experimental/coroutine。Windows SDK的winrt/base.h在C++17下选择该废弃头；插件和宿主现在改用C++20，原生回调回归脚本同步使用/std:c++20，使SDK使用标准coroutine。没有通过屏蔽静态断言绕过问题。

本地ARM64编译并运行包含winrt/base.h且要求__cpp_lib_coroutine的探针成功；新工具链和双架构最终结果继续由新提交的Actions确认。

C++20完整回归补充：修复插件头中的未声明always_false_v、类内多余限定名、大小写转换的const参数及无效return、accumulate在C++20下移动累加值与宽字符串空拼接；宿主UTF-8文件路径改用std::u8string构造，避免C++20废弃u8path导致/WX失败。新增cxx20_compatibility_test并接入原生回调回归。本地ARM64完整Release构建通过（C++20项目配置，0.1.0+5），原生回调与C++20头/字符串/variant/协程/UTF-8路径测试通过。随后推送进行远端双架构验证。
