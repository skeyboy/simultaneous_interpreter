# 译员同传 · Simultaneous Interpreter

Windows Flutter 模块化工程骨架，包含本地 Asset Web 页面与双向桥接演示。英文目录及项目名为 `simultaneous_interpreter`。

Windows 参数化打包入口现提供 [Jenkins 部署与使用](docs/jenkins-packaging.md)：选择 Web 分支、Debug/Release 和 npm script，生成内置 assets 安装包，保留构建记录并推送飞书。GitHub Actions 保留原有触发和验证流程，Jenkins 可独立运行。

当前未接入语音识别、翻译或语音合成服务。macOS 仅预留扩展边界，无 macOS runner。

## 启动 Windows 应用

构建基线为 Flutter 3.47.8 / Dart 3.13.7，另需 Visual Studio 的「使用 C++ 的桌面开发」组件、Windows SDK、NuGet CLI（加入 PATH），以及 Microsoft Edge WebView2 Runtime。当前锁定的 auto_route 使用了 Flutter 3.41.4 尚未提供的接口，不能继续使用旧版 SDK。

如果工程位于 X: / Y: / UNC 共享盘，请先执行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tool\run_windows.ps1`，在 C:\si 本地副本启动。下面的 Flutter 命令应在本地磁盘执行。

在项目根目录执行：

```sh
flutter pub get
dart run tool/generate.dart
flutter analyze
```

随后进入桌面应用：

```sh
cd apps/desktop
flutter run -d windows
flutter build windows --release
```

生成 exe 安装包及便携包请使用下面的打包入口。

## Windows exe 打包（Intel/AMD x64 与 ARM64）

支持分别生成 x64（Intel/AMD 64 位）及 ARM64 原生安装包。需要对应架构的 Flutter/Dart SDK、Visual Studio C++ 工具链（含目标架构的运行库）、NuGet，以及 [Inno Setup 6.3+](https://jrsoftware.org/isdl.php)。Flutter 根据 SDK 的架构选择目标，不能在同一个 SDK 中用参数切换架构；两种包由 CI 的独立构建机生成。Windows ARM64 也可通过 x64 模拟运行独立的 x64 Flutter SDK 来生成 x64 包。

**向不同 PC 分发时使用 `windows-universal-<mode>-setup.exe`**（见下方合并命令）。单架构入口必须显式指定 `-Architecture`，不再自动采用构建机架构。`arm64` 安装包不能在 Intel/AMD PC 安装，即使两台电脑都运行 Windows 11。

如果旧安装包提示 `This program does not support the version of Windows your computer is running.`，这是 Inno Setup 的架构不匹配提示：先核对安装包名和“设置 → 系统 → 系统信息”中的系统类型，Intel/AMD 64 位电脑改用 x64 或 universal 包。新安装器会直接说明所需架构和应下载的包。Windows 版本低于最低要求会触发另一条版本提示；不能通过删除架构限制或改文件名使 ARM64 程序在 x64 Windows 上运行。诊断和验证记录见 [分发兼容性修复](docs/windows-distribution-compatibility.md)。

在本地磁盘的仓库根目录执行：

```powershell
# Intel/AMD Windows + x64 Flutter SDK
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tool\package_windows.ps1 -Architecture x64

# ARM Windows + ARM64 Flutter SDK
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tool\package_windows.ps1 -Architecture arm64
```

共享盘工程请先运行 `tool/prepare_windows_debug.ps1`，再执行 `C:\si\tool\package_windows.ps1`。打包默认包含依赖安装、代码生成、Release 构建；已有对应架构的 Release 可加 `-SkipBuild` 仅重新打包（仍检查 PE 架构）。可用 `-IsccPath` 指定 ISCC.exe，用 `-OutputDirectory` 指定产物目录。只需便携包时加 `-PortableOnly`，无需 Inno Setup，也不会下载 WebView2 引导程序。

产物在构建仓库的 `dist/windows/`，版本取自 `apps/desktop/pubspec.yaml`：

- `simultaneous-interpreter-0.1.0+1-windows-x64-setup.exe` / `...-arm64-setup.exe`：单文件安装器，按当前用户安装，提供开始菜单、可选桌面快捷方式及卸载入口。
- `...-portable.zip`：包含程序 exe、全部插件 DLL、VC++ 运行库及 data/assets；解压整个目录后运行 `simultaneous_interpreter.exe`，不能只复制其中的 exe。
- `...sha256`：安装器及便携包的 SHA-256 校验值。

x64 包要求 Windows 10 1809+；ARM64 包要求 Windows 11 ARM64。安装器内含 Microsoft WebView2 在线引导程序：缺少 Runtime 时联网安装，失败会阻止应用安装并提示重试。打包时需要联网获取该引导程序，并验证 Microsoft 数字签名；便携包使用前需自行安装 WebView2 Runtime。安装包当前未做代码签名，Windows 可能显示未知发布者。升级前请从系统托盘退出运行中的应用。

默认通过 Jenkins 总流水线统一构建 Web，并调度 x64 / ARM64 子流水线；安装包合并、下载与飞书通知均在总流水线完成。`.github/workflows/windows.yml` 保持原有 push、pull_request、release 和手动触发配置。

### 合并为自动选择架构的安装包

打包时可添加 `-StartupUrl 'http://192.168.0.15:8081/interpreter'`，应用启动后会直接加载该地址；单架构脚本 `package_windows.ps1` 和统一脚本 `package_windows_universal.ps1` 均支持。参数只允许完整 HTTP/HTTPS URL，支持路径、查询参数和锚点；不允许用户名、密码或无效端口。未传入或传空字符串时，启动仍加载内置 assets 中的 HTML（原有 `WEB_ROOT` 设置仍有效）。显式在开发页选择 HTML 目录时以该目录为准。

参数写入 exe 同目录的 `startup.json`（UTF-8，无 BOM），便携包和安装包都会携带。统一合并时请再次传入 `-StartupUrl`，它会统一覆盖两种架构的启动设置；不传参数即恢复默认 HTML。`-SkipBuild` 可以复用已支持该配置的新版应用，但旧版 exe 必须先重新构建。URL 访问失败时显示原有加载错误，不会悄悄切回本地 HTML。手动触发 GitHub Actions 时也可填写 `startup_url` 输入。

用同一次源码构建出的、版本号和 build number 相同的两个便携 ZIP，生成一个包含两种原生程序的安装器：

```powershell
.\tool\package_windows_universal.ps1 `
  -X64Package 'C:\si-x64\dist\windows\simultaneous-interpreter-0.1.0+1-windows-x64-portable.zip' `
  -Arm64Package 'C:\si\dist\windows\simultaneous-interpreter-0.1.0+1-windows-arm64-portable.zip' `
  -StartupUrl 'http://192.168.0.15:8081/interpreter'
```

需要 Inno Setup 6.3+；可通过 `-IsccPath` 指定编译器，通过 `-OutputDirectory` 指定输出目录。输出名为 `dist/windows/simultaneous-interpreter-<version>+<build>-windows-universal-setup.exe` 及 SHA-256 文件。添加 `-ValidateOnly` 仅解压和校验输入，不编译安装器。脚本核对 exe 内版本、全部 exe/DLL 的 PE 架构、AOT 快照架构及必要资源，拒绝版本不一致或架构混装的输入。

从 UNC 共享目录打包时，默认产物也位于该共享目录；X: 等映射盘可能在其他进程或会话中不可用。需要本机直接下载/打开的安装包时，添加 `-OutputDirectory 'C:\si-releases\20261113'`，并使用该目录下实际存在的绝对路径分享文件链接，不要将 UNC 路径替换为未验证的盘符路径。

用户只需下载并运行这一个 setup.exe。安装器通过系统架构检测选择内容：Intel/AMD Windows 安装到 `{app}\bin\x64`，Windows 11 ARM64 安装到 `{app}\bin\arm64`；开始菜单、桌面快捷方式和安装后启动均指向所选版本。ARM64 系统优先原生 ARM64，不会因为安装器进程处于模拟环境而误选 x64。32 位 Windows 和 Windows 10 ARM64 不受支持。

安装器沿用同一 AppId、用户安装目录及卸载入口，可覆盖升级现有安装；升级前从托盘退出应用。它内含两套程序，文件会更大，安装时仅展开所选架构。WebView2 仍在缺少 Runtime 时通过内置引导程序联网安装。Jenkins 总流水线在两个架构子任务成功后校验并合并，在总任务的构建记录中下载 universal 安装包。

## 模块

| 目录 | 职责 |
| --- | --- |
| `apps/desktop` | Windows runner、启动、DI 组合根、auto_route、Web assets |
| `modules/core` | 应用信息与原生窗口服务契约，平台实现位于桌面宿主 |
| `packages/app_update` | Web 驱动的更新任务、下载恢复、包验证及 Windows 安装辅助进程；[配置和接入](packages/app_update/README.md) |
| `modules/web_bridge` | 不依赖 Flutter 的命名 handler 注册框架、RPC 分发与客户端 |
| `modules/webview` | WebView2 环境、本地 HTTP 页面、桥接传输与事件 |
| `modules/web_server` | shelf + shelf_static，指定目录的 loopback 静态服务 |
| `modules/logging` | 跨窗口结构化日志与独立实时查看页 |
| `modules/localization` | slang 中英文资源及生成代码 |
| `modules/interpretation` | Riverpod 状态、工作台页面、业务 handler 注册 |
| `tool` | 跨平台代码生成入口 |

使用原生 Dart Pub Workspace，共享根目录 `pubspec.lock`；模块是可独立演进的 Dart/Flutter packages，不采用 add-to-app 的 `flutter create -t module`。

## 验证

```sh
cd modules/web_bridge
dart test
```

Windows CI 配置位于 `.github/workflows/windows.yml`，执行生成、分析、协议测试和 release 构建。新增代码后提交生成文件与根 lockfile；勿手改生成文件。

进一步阅读：[架构方案](docs/architecture.md)、[桥接协议](docs/bridge.md)、[Web 驱动应用更新方案](docs/app-update-plan.md)。

本次功能分组及提交验证见[功能提交日志表](docs/commit-log.md)。

本轮文档与代码复核、已落实的优化及后续边界见 [优化复核](docs/optimization-review.md)，检查结果见 [验证记录](docs/validation.md)。

## VSCode Windows 调试（共享盘工程）

`ERROR_INVALID_FUNCTION` 出现在插件符号链接创建阶段：X: / Y: / mac UNC 共享目录不支持 Flutter 所需的链接。`flutter pub outdated` 只是依赖更新提示，与启动失败无关。开启开发者模式不能让共享文件系统获得链接能力。

从共享目录一条命令准备并启动本地应用：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tool\run_windows.ps1
```

该入口先同步至 C:\si 并在那里安装依赖，再从 C:\si\apps\desktop 执行 flutter run。若需跳过开发页，可加 -SkipDevPage。同步可能覆盖本地同名源码，先回写或备份本地改动。VSCode 的当前文件“Run/Debug”可能仍使用共享目录；调试时应打开 windows-local.code-workspace 并选择“译员同传 Windows（本地调试）”。

本项目提供 `.vscode/launch.json`、`tasks.json` 和 `tool/prepare_windows_debug.ps1`：

1. 在共享工程打开 VSCode，选择“译员同传 Windows（本地调试）”并按 F5。启动前任务将源码增量复制到 `C:\si`（排除 .git、构建缓存和插件链接），执行 flutter pub get，然后从本地 apps/desktop 启动 Windows 调试。
2. 为使断点和热重载使用同一份文件，准备完成后通过“文件 → 从文件打开工作区”打开 `windows-local.code-workspace`。之后在 C:\si 的源码中编辑和 F5 调试；该目录内的准备任务不会再次复制源码。
3. 本地副本是独立工作目录，编辑不会自动回写共享工程。完成后仅将所改源码同步回共享目录。若再次从共享工程执行 F5，会用共享目录中的同名文件覆盖本地文件，请先保存并回写本地改动。源端删除的文件不会自动删除本地副本中的文件；重命名/删除源码后需手动处理对应本地文件。

当前路径约定为 C:\si，避免 MSBuild 超过 260 字符限制。若需要改目录，必须同时修改 launch.json 的 program/cwd、工作区文件的 path，以及准备脚本默认 Destination。

准备脚本需要 PATH 可用的 Flutter 和 NuGet CLI。本机 NuGet 位于 `%USERPROFILE%\Documents\developments\nuget`，脚本和调试配置包含该目录；其他机器可将 NuGet 安装目录加入 PATH 并重启 VSCode。需要 VSCode Dart / Flutter 扩展及 Visual Studio C++ 工具链。

命令行也可手动准备：
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tool\prepare_windows_debug.ps1
```

2026-11-09：已从 UNC 共享工程执行准备任务成功，本地 flutter pub get 和插件链接创建通过；VSCode F5 的 UI 操作尚未自动验收。此前同一 C:\si 目录已通过 Windows ARM64 原生构建和启动。

## Windows 多窗口 demo
网页支持通过 JS 新建原生窗口、当前窗口置顶与取消置顶，并提供验证按钮。每个窗口独立运行 Flutter/WebView。API、实现和实机结果见 [窗口方案](docs/windows.md)。

## 结构与统一检查
模块公开入口只做 export，实现按 src/ 职责组织；宿主启动、平台适配和原生通道分离。详见 [当前架构及目录](docs/architecture.md)。依赖安装和代码生成后，执行 `dart run tool/check.dart` 可统一运行分析、Dart/JS 测试及 JS 语法检查。



## 开发前置页

Release 隐藏业务页顶部“同传工作台”调试工具栏及底部 JS 调试状态（例如“尚未调用 JS”），WebView 占满内容区域。Debug 保留原有工具栏和状态展示。

普通 F5 / flutter run 的 Debug 模式先显示“开发启动页”，点击“进入应用”打开业务首页。可填写包含 index.html 的目录，再启动本地静态服务进入业务；留空使用内置 demo。Release/Profile 自动启动默认服务并进入业务。自动测试可用 --dart-define=SKIP_DEV_PAGE=true 跳过。

也可在启动页的“网页 URL”中输入完整的 HTTP/HTTPS 地址（例如 `http://localhost:5173`），点击“加载网页”或按回车，在应用内 WebView 中直接打开该页面，无需启动本地静态服务。支持路径、查询参数和锚点；地址格式错误会在输入框下提示，初始化失败可修改后重试。网页如需使用原生桥接，须自行接入桥接 SDK。导航范围仍限制为输入地址的同源页面。

## 关闭与后台运行

关闭主窗口只会将主窗口隐藏到 Windows 系统托盘，不改变副窗口的显示；点击“译员同传”托盘图标只恢复主窗口；图标可能在通知区域的“隐藏的图标”中。右键托盘 →“退出应用”才会彻底退出。副窗口单独关闭仍正常销毁。实现与测试方式见 [窗口与托盘说明](docs/windows.md)。


## 本地 HTTP 静态服务

已使用 shelf: ^1.4.3、shelf_static: ^1.2.0 新建 modules/web_server。开发前置页可指定 HTML 文件夹，或通过 --dart-define=WEB_ROOT=C:/web-demo 配置；服务绑定 127.0.0.1 随机端口。关闭到托盘会保留服务，显式退出才停止。[服务架构与用法](docs/web-server.md)。

JS 创建窗口现在支持标题、尺寸、位置、初始置顶和 JSON data；新窗口调用 window.getContext 获取参数。[窗口 API 与托盘回归](docs/windows.md)。


窗口显示彼此独立：主窗口在后台时，现有副窗口保持显示，新建副窗口也照常显示；只有托盘“退出应用”会结束所有窗口。


## 日志窗口与多 handler

开发页、业务工具栏及网页均可“查看日志”，支持跨窗口实时汇总、搜索、级别筛选、暂停和清空当前显示。日志窗口独立显示，关闭可重开；历史保留在本次进程内，最多 1000 条。[日志说明](docs/logging.md)。

桥接支持多个 addJavaScriptHandler 名称，按 registry 注册/解绑；JS 使用 interpreter.createClient(name)，所有调用统一使用 key/data 消息。网页“多 handler 验证”和 Flutter 扩展按钮可验证动态注册，消息按钮通过 receiveFlutter 发送 key/data 消息。[框架架构与使用](docs/bridge.md)。


## 快捷键功能模块

快捷键业务由独立 interpreter_shortcuts 模块提供：JS 配置、Dart 文件持久化与启动恢复、hotkey_manager 全局注册、Web 业务执行确认。主 engine 统一持有系统热键，副窗口经原生通道管理同域配置；后台不依赖 WebView 焦点。模块说明见 [快捷键模块](modules/shortcuts/README.md)。

Windows 页面支持 F5 / Ctrl+R 普通刷新，加载失败时也可重试。麦克风请求会显示来源与允许/拒绝弹窗，并查询 Windows 设备访问状态；已允许的网站授权保存到当前 Windows 用户本地，窗口关闭及应用重启后仍有效，同源再次请求不重复询问。系统拒绝时清除该网站记录并提供隐私设置入口。已修复 Windows 权限空回复崩溃；来源限制及流程见 [网页权限与刷新](docs/web-permissions-and-refresh.md)。

本地 assets demo 顶部的“麦克风硬件检测”支持开始检测、输入电平、停止释放，以及“自动验证（2 秒后释放）”；不保存、上传或播放音频。请从默认本地工作台进入，开发启动页不填写在线 URL。


2026-11-13：快捷键业务已提取为独立模块，生产入口、配置域隔离、文件保存和多语言错误提示说明见 [模块文档](modules/shortcuts/README.md)。Debug 模拟测试继续独立，真实测试复用模块；早期 Debug 注册表数据不覆盖新文件配置。

## Web 驱动快捷键对接

新增 interpreterSetShortcuts 完整配置接口与 interpreterShortcut 动作回传，接入现有 modules/shortcuts。Web 决定配置和动作业务，App 初始化/更新绑定并监听全局键盘；绑定随 Web 文档失效清理，不硬编码示例动作。Debug Demo 和自动验证见 [快捷键 Demo](docs/shortcut-demo.md)，接口与限制见 [模块说明](modules/shortcuts/README.md)。

## 发布版本与自动 build

打包默认自动递增本地 build；-ReleaseVersion v2.3.8 设置发布版本，Flutter exe、安装器和包名保持一致。CI 发布版本由 GitHub Release 标签设置，双架构及统一安装器共享流水线 build；workflow_dispatch 可填写 release_version。详见 [版本管理](docs/windows.md)。

### 将已验证的 Windows 包发布到 GitHub Release

使用 GitHub CLI 登录后，在本仓库执行下面的命令。将示例分支替换为包含发布脚本的分支，将 `52512711974` 换成成功的 Windows validation 运行 ID（Actions 地址最后的数字）。

```sh
gh workflow run windows.yml --ref fix/windows-2.3.9-inno-zh -f publish_run=52512711974
```

填写 `publish_run` 时仅执行发布任务，直接在 GitHub 读取原运行的产物。留空时保持原构建流程。发布任务仅使用 GitHub 自带的令牌，无需配置 OSS。也可以使用 Python 3.9+ 和已登录的 gh 在本地执行，首次运行去掉 `--publish` 可以预检。

```sh
python3 tool/publish_windows_release.py --run 52512711974 --cache build/release-cache
python3 tool/publish_windows_release.py --run 52512711974 --cache build/release-cache --publish
```

工具检查运行状态、三个 Actions 压缩包的 SHA-256、版本、前端提交及资源摘要、五个发布文件的 SHA-256。标签取自安装包版本（例如 `2.3.9+42` 对应 `v2.3.9`），指向原运行的宿主提交。发布内容限于三个安装器、两个便携包和 `SHA256SUMS.txt`。检查 GitHub 草稿中的文件摘要后才发布。重复执行会跳过相同文件，标签冲突、文件冲突或无关草稿会中止。公开仓库的正式 Release 可被公开下载。可用 `gh release download v2.3.9 -p '*universal*setup.exe'` 取回通用安装器。
