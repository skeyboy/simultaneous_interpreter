# Asset 更新不生效：诊断与版本加载

日期：2026-11-23

## 结论与证据

这是资源交付链路的新旧版本一致性问题。当前工程中已确认的调试同步缺口与参数处理错误已修复；浏览器持久化缓存属于额外风险，未取得具体故障资源与现场请求记录，不能断言每一种“不生效”都是缓存问题。

本次工作区现场：共享盘 `apps/desktop/assets/web/debug/web-build.json` 不存在，但 `C:/si` 留有 2026-11-18 的 Debug/development 包，Web commit 为 `cc9b33cfe9d3d143e96edf65f420a4925519874f`，资源摘要为 `15c2367c17102b8099d45d9140c1c0e9461a865735ce12f15f03d9552f8d45e4`，229 个文件；旧包本身通过清单验证。这说明“清单正确”与“本次期望的新资源”是两个不同条件。

| 环节 | 原有行为与问题 | 本次处理 |
| --- | --- | --- |
| Web 来源 | 从选定 Git commit 的隔离副本构建；本地未提交改动不进入包 | 保持明确的提交快照语义，调试时确认提交和实际分支 |
| 调试参数 | 已有 Debug 清单时，`run_windows.ps1` 不因显式 WebBranch/WebCommit/WebMode 而重新构建 | 任一显式 Web 参数都触发构建；Demo 混入业务参数直接报错 |
| 共享盘到本地 | `prepare_windows_debug.ps1` 排除 generated assets，F5 准备流程未补同步，旧的本地 bundle 得以保留 | 源有清单时，通过原有校验/整目录替换流程同步；源无清单而本地有旧包时明确警告并给出重建方式 |
| Flutter/CMake | pubspec 的目录声明不递归普通子目录；项目已通过 CMake 递归复制业务目录 | 现有补偿机制正确，不改成 rootBundle；Web 变化需完整停止后重新 build/run，热重载或页面 F5 不会执行 CMake 复制 |
| 打包/安装 | 打包验证逐文件清单；CMake 清输出，Inno Setup 清安装目录下旧 Web 树再复制 | 沿用这些机制；整套 EXE、DLL、data 必须一起分发，不能只换应用 EXE |
| 启动 | 只看清单存在和 appMode，没有实际内容校验或 EXE 到资源绑定 | 启动校验完整文件集合、逐文件 SHA-256、总摘要、模式与清单；打包时把预期摘要编译进 Dart |
| WebView | 用户目录仅按 debug/release、环境 profile 区分，升级复用；HTTP 虽已有 no-store，但不能阻止既有 Service Worker 返回自己缓存的数据 | 内置业务资源使用内容版本派生 WebView 用户目录，隔离 HTTP 缓存、Service Worker、CacheStorage、IndexedDB |
| 业务数据 | 宿主 DPAPI 持久化 localStorage 设置 | 保持稳定业务 profile；资源版本不清登录与设置，业务设置变更需专门迁移 |

另外，当前未提交的 VS Code 启动配置包含远程 `DEBUG_STARTUP_URL`。选中该配置时加载的是远程页面，修改本地 assets 自然不会影响它。`WEB_ROOT`、显式目录、远程 URL、Demo 都应先确认实际加载来源；它们不是内置业务资源校验/隔离方案的对象。

## 实际加载链路

```text
Web branch → 固定 Web SHA → npm/Vite → artifact + web-build.json
 → assets/web/<debug|release>（校验后整包替换）
 → Flutter Windows build → CMake install 递归复制
 → EXE 旁 data/flutter_assets/assets/web/<mode>
 → 便携包 / Inno Setup 安装（移除旧 Web 树）
 → 启动读取磁盘清单 + 校验内容 + 核对 EXE 编译时资源摘要
 → 主 engine 启动共享本地 HTTP 服务 → WebView /interpreter
```

业务页面使用磁盘 HTTP 服务，不从 `AssetManifest` 解包，也不把业务资源复制到 AppData 后重复使用。AppData 保存浏览器数据、端口和业务状态；因此清 Flutter rootBundle 缓存不是这里的通用修复。

## 已实施的版本加载方案

版本分成三种身份，不将它们混为一个版本号：

1. **应用身份**：`major.minor.patch+build`。现有 `Resolve-WindowsPackageVersion` 分配递增 build，CI 同一组双架构共享同一版本。本次保留用户已修改的 `2.3.8+1` 基线，不另行覆盖；正式修复包通过现有分配器生成新 build。
2. **资源身份**：清单 schemaVersion=1、appMode、Web commit、逐文件摘要和 resourceSha256。沿用现有 schema，旧清单无需重写；新宿主可验证现有完整 artifact。
3. **浏览器身份**：`bundle-<SHA256(runtimeProfile + "|" + resourceSha256)>`。最终目录仍由 DesktopWebRuntime 加入模式，即 `<应用支持目录>/WebView2/<mode>/bundle-<hash>`。相同环境、相同资源复用；任意内容变化，即使应用版本没变，也创建独立浏览器目录。

打包脚本传入 `--dart-define=WEB_RESOURCE_SHA256=<摘要>`，启动摘要不匹配立即停止，不回退到旧资源。`package-version.json`、单架构/universal 的 `.result.json` 增加 `webResourceSha256`（单架构包内版本文件也记录 Web commit），运行日志记录实际目录、Web commit、摘要和 browserProfile，便于比较构建、安装、运行三个阶段。

端口、进程单实例、共享 HTTP 服务、快捷键及 DPAPI 状态继续使用稳定业务 profile。这样同一资源的窗口共享浏览器身份，资源升级又不会把旧 Service Worker 带进新页面。测试专用 `DEBUG_WEBVIEW_PROFILE` 若显式设置，会按现有逻辑覆盖浏览器目录，应在排查正式升级行为时取消它。

没有将 URL 改成 `/版本/interpreter`：现有 Vite 使用根路径 `/static`、`/assets` 和 history 路由，简单给入口加 `?version=` 或目录前缀不能自动覆盖所有动态 import、Worker、WASM、fetch，且可能破坏路由。当前“校验并绑定单个活动资源包 + 浏览器按内容版本隔离”覆盖同名资源更新，无需修改上游 Web 源码。

如未来需要同一安装目录并存多个资源版本，需另设计版本指针的原子切换、每版 manifest 与 EXE 的绑定、Vite base、回滚和清理策略；不能仅扫描目录选择最大版本。当前升级/回滚按完整应用包进行。

## 操作与排查

更新内置 Debug 资源并重新启动（先结束原进程）：

```powershell
./tool/run_windows.ps1 -Destination C:/si -BuildWeb -WebBranch test_yz_2.3.8 -WebMode development
```

F5 前如需同步业务资源，先在真实 Git 工作区执行 `build_web.ps1 -Mode debug` 并明确分支/环境，再执行调试准备任务；仅做宿主代码或远程页面调试可复用本地包，但源包缺失时必须留意脚本警告。Web 修改需先提交到选定 SHA/分支，脚本不会将任意未提交文件混入正式构建。

正式打包在本地工作区运行 `package_windows.ps1`，指定预期 WebBranch/WebMode 或固定完整 WebCommit；新分支可通过 AppBranch 明确选择已有环境映射。新行为必须完整重建宿主；`-SkipBuild` 只能重发已有二进制，不能给旧 EXE 增加校验或摘要绑定。现有 build 分配器会产生新应用 build，不要复用已经发布的版本身份。

排查顺序：先看日志实际 URL/目录，确认不是远程或外部目录；再比较 artifact、输出 bundle、安装目录里的 Web commit 和摘要；使用 `node tool/web_assets.cjs verify --mode <mode> --artifact <目录>` 验证磁盘；最后观察特定请求与业务状态。若三个阶段内容相同但仍显示旧值，继续检查服务器 API、localStorage/宿主持久化的配置和前端业务逻辑，不能把所有问题归结为 asset 缓存。

浏览器目录按内容增长，本次不自动删除旧目录，便于回滚且避免删除仍在使用的数据。IndexedDB、sessionStorage、Cookie 等浏览器原生数据不会自动迁移到新内容目录；现有产品依赖宿主恢复 localStorage 的登录和设置。如果上游新增这类持久化依赖，应先增加专门迁移，再发布。资源完整性校验需要读取全部资源，有启动 I/O 成本；它不是安装包签名机制，也不覆盖运行过程中手工改磁盘文件的热更新。

## 验证

- `test_debug_asset_sync.ps1`：使用真实准备/资源安装脚本验证新入口同步和旧 chunk 删除；验证已有 artifact 下显式 Web 分支仍触发构建，以及 Demo 参数冲突。
- `bundled_web_resources_test.dart`：相同内容身份稳定、内容变化隔离、稳定业务 profile、EXE 摘要不匹配、内容篡改、缺失/额外文件、错误模式、错误总摘要、路径越界。
- 既有 `test_web_assets.cjs`、`test_web_build_cache.cjs`、`test_package_version.ps1`：资源清单、缓存与版本分配回归。
- 本次未生成并安装新的 EXE；真实安装升级和 WebView2 浏览器行为仍需用新完整构建包验收。

本次结果：本地隔离目录中的相关桌面测试 7 项、web_server 测试 12 项通过；修改的 Dart 文件静态检查无问题，PowerShell 语法、调试同步/参数、Web artifact/cache、应用版本分配回归均通过。新 Dart 校验器也读取并验证了 `C:/si` 的真实 229 文件资源包，摘要与 Node 工具一致；本机 JIT 探测耗时约 3.9 秒（非 Release 性能基准），全量校验是明确的启动成本，副 engine 启动也会验证自己的加载目录。
