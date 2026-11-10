# 译员同传 · Simultaneous Interpreter

Windows Flutter 模块化工程骨架，包含本地 Asset Web 页面与双向桥接演示。英文目录及项目名为 `simultaneous_interpreter`。

当前未接入语音识别、翻译或语音合成服务。macOS 仅预留扩展边界，无 macOS runner。

## 启动 Windows 应用

需要 Flutter 3.41.4 / Dart 3.11.1 或兼容 SDK，Visual Studio 的「使用 C++ 的桌面开发」组件、Windows SDK、NuGet CLI（加入 PATH），以及 Microsoft Edge WebView2 Runtime。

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

发布时分发整个 `build/windows/x64/runner/Release/`，包括插件 DLL、data 和 assets；目标机器需要安装 WebView2 Runtime。

## 模块

| 目录 | 职责 |
| --- | --- |
| `apps/desktop` | Windows runner、启动、DI 组合根、auto_route、Web assets |
| `modules/core` | 应用信息与原生窗口服务契约，平台实现位于桌面宿主 |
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

进一步阅读：[架构方案](docs/architecture.md)、[桥接协议](docs/bridge.md)。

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

普通 F5 / flutter run 的 Debug 模式先显示“开发启动页”，点击“进入应用”打开业务首页。可填写包含 index.html 的目录，再启动本地静态服务进入业务；留空使用内置 demo。Release/Profile 自动启动默认服务并进入业务。自动测试可用 --dart-define=SKIP_DEV_PAGE=true 跳过。

## 关闭与后台运行

关闭主窗口只会将主窗口隐藏到 Windows 系统托盘，不改变副窗口的显示；点击“译员同传”托盘图标只恢复主窗口；图标可能在通知区域的“隐藏的图标”中。右键托盘 →“退出应用”才会彻底退出。副窗口单独关闭仍正常销毁。实现与测试方式见 [窗口与托盘说明](docs/windows.md)。


## 本地 HTTP 静态服务

已使用 shelf: ^1.4.3、shelf_static: ^1.2.0 新建 modules/web_server。开发前置页可指定 HTML 文件夹，或通过 --dart-define=WEB_ROOT=C:/web-demo 配置；服务绑定 127.0.0.1 随机端口。关闭到托盘会保留服务，显式退出才停止。[服务架构与用法](docs/web-server.md)。

JS 创建窗口现在支持标题、尺寸、位置、初始置顶和 JSON data；新窗口调用 window.getContext 获取参数。[窗口 API 与托盘回归](docs/windows.md)。


窗口显示彼此独立：主窗口在后台时，现有副窗口保持显示，新建副窗口也照常显示；只有托盘“退出应用”会结束所有窗口。


## 日志窗口与多 handler

开发页、业务工具栏及网页均可“查看日志”，支持跨窗口实时汇总、搜索、级别筛选、暂停和清空当前显示。日志窗口独立显示，关闭可重开；历史保留在本次进程内，最多 1000 条。[日志说明](docs/logging.md)。

桥接支持多个 addJavaScriptHandler 名称，按 registry 注册/解绑；JS 使用 interpreter.createClient(name)，所有调用统一使用 key/data 消息。网页“多 handler 验证”和 Flutter 扩展按钮可验证动态注册，消息按钮通过 receiveFlutter 发送 key/data 消息。[框架架构与使用](docs/bridge.md)。


## 快捷键扩展设计（待实现）

快捷键的作用域、捕获、注册/触发、冲突与生命周期见 [快捷键方案](docs/shortcuts.md)，配置模型见 [JSON Schema](docs/shortcut-binding.schema.json)。采用独立 shortcutBridge、Dart 配置协调器与 JS/Flutter 焦点适配器，后台热键由进程级托盘服务持有。当前为设计契约，相关 RPC 与系统热键尚未接入。
