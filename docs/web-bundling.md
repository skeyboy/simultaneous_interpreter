# Web 内置资源构建

> 当前交付格式已改为 ZIP：assets 仅携带 `web.zip` 与清单，Flutter/Dart 按实际安装版本解压后映射静态服务。当前流程及验证见 [ZIP 版本资源方案](zip-versioned-web-assets.md)；本页后续历史散文件描述由新方案替代。

应用 EXE 与安装器 EXE 的区别、Debug/Release 命令及通用包压缩见 [Windows 打包说明](windows-packaging-and-size.md)。

资源更新不生效的链路诊断、已修复的调试同步问题及按内容版本加载方案见 [Asset 更新诊断](asset-update-diagnosis.md)。内置业务包现在启动时验证逐文件摘要，正式打包将资源摘要编译进宿主；WebView 缓存目录按资源内容隔离，业务数据继续使用稳定 profile。

从代码更新、构建发布、客户端下载、helper 交接、安装器执行到新资源加载的流程图与时序图，见 [更新到安装执行全流程](asset-update-diagnosis.md#从资源更新到安装执行的完整流程)。

## 约定

Web 源码放在 `web/conference-translation-control`，由 `.gitmodules` 引用 GitHub 远程仓库。该目录必须是完整 Git checkout，包含 package.json、src 和有效 .git。单独复制 node_modules 不能作为构建输入；已有手工放入的非 Git 目录不会被脚本清理或覆盖。

宿主只读取和 fetch 该仓库，在本地临时目录建立独立源码检出，执行原项目的 npm ci 和 Vite CLI。路由采用环境变量 VITE_ROUTER_TYPE=history，base=/，输出目录位于临时构建目录。Web package.json、Vite 配置及业务源码均不修改；Vite 插件生成的声明文件只会写入临时检出。

每次实际 Web 构建前强制执行 Git fetch；按分支打包时使用刚更新的 origin/<branch>，指定 WebCommit 时也先同步远程再检出该 SHA。拉取失败立即停止，不使用旧代码继续 npm 打包。不会在手工源码工作目录执行 merge/reset；自动切换和检出在隔离副本完成，保留原分支和本地文件。同一次双架构构建的第二个架构使用 PrebuiltWebDirectory 校验并复用首个 Web artifact，不再次更新源码以保持版本一致。

相同输入可复用经过完整清单校验的本地 Web 缓存；默认在线流程仍先同步 Git。需要强制重新 npm/Vite 构建时使用 `-DisableWebCache`。缓存实现及签名校验的工具缓存作为构建脚本依赖一同管理，凭据或环境变量值不写入缓存清单。

单架构和通用包完成后，控制台输出 Web branch、完整 Web commit、GitHub commit URL；旁边的 `<包名>.result.json` 保存应用版本、构建模式、Web 环境、分支、提交和产物地址。Web 构建清单同时记录来源。明确指定旧 SHA 时，该 SHA 优先于最新分支，结果会如实记录实际提交。

要求 Node 24.x、npm 11.x，以及现有 Flutter/Windows 工具链。默认分支和环境映射位于 `config/web-build.json`；当前应用 main 对应手工提供仓库所在的 Web test_yz_2.3.8，gray 对应 Web gray。未知应用分支需明确传入 Web 分支和 mode，不默默猜测。Release tag CI 使用 gitlink 锁定的 Web 提交。

## GitHub Actions 私有 Web 仓库权限

应用仓库与 Web 仓库分别检出：应用使用当前仓库的 `GITHUB_TOKEN`，Web 使用
应用仓库 Actions secret `WEB_REPO_TOKEN`。该 secret 必须能读取私有仓库
`ttsszzyy/conference-translation-control`；默认 `GITHUB_TOKEN` 不具备跨仓库权限。
可使用仅授权 Web 仓库、具有 Contents 读取权限的 fine-grained token，并完成
仓库所属账号/组织要求的批准。不要将 token 写入代码或构建参数。

配置入口：应用仓库 Settings → Secrets and variables → Actions → New repository secret。
缺少 secret 时流程会在检出 Web 前报告配置错误。secret 已存在但过期、仓库授权错误或
组织审批未通过时，需要更新凭据；私有仓库可能仍返回 `Repository not found`。

初次检出使用应用 gitlink 锁定的 Web SHA；随后的 Web 构建继续按原规则 fetch 最新分支，
Release 标签或显式 WebCommit 使用指定 SHA。Web 检出保留其局部 Git 凭据供构建 fetch，
应用检出不持久化凭据，避免当前仓库的授权覆盖 Web 仓库授权。

CI 的浅克隆在 fetch 新分支后，HEAD 可能仍指向 gitlink 的旧提交。仅 clone 该目录
不保证隔离副本含有新 SHA；因此每次在受管构建目录中 checkout 前，先从本地源仓库
fetch 目标 SHA。该步骤不额外访问远端，也不改变用户源码目录的分支或工作区。
`tool/test_web_cache_integration.cjs` 覆盖浅克隆新提交和隔离目录复用的回归场景。

Windows runner 的 TEMP 可能使用 `RUNNER~1` 等 8.3 短路径，而 Git 返回长路径。
受管目录检查先解析文件系统真实路径并按 Windows 路径规则比较，避免误拒绝同一目录；
所有权文件、独立 `.git` 和符号链接检查仍保留。集成测试在支持短文件名的 Windows
卷上主动使用短路径，覆盖该 CI 环境差异。

`tool/check.dart` 优先使用已安装的 PowerShell 7（`pwsh.exe`）运行 Windows 打包回归，
与 Actions 的 `shell: pwsh` 保持一致，避免跨版本模块自动加载差异导致 `Get-FileHash`
不可用。没有安装 PowerShell 7 的本地机器仍回退到系统 Windows PowerShell。

## 本地构建

在真实 Git 工作区中生成资源：

```powershell
./tool/build_web.ps1 -Mode debug -WebBranch test_yz_2.3.8 -WebMode development
./tool/build_web.ps1 -Mode release -WebBranch test_yz_2.3.8 -WebMode production

# 完整 SHA 可复现，不改变 Web 工作目录所在分支
./tool/build_web.ps1 -Mode release -WebCommit <40位SHA> -WebMode production
```

产物分别替换 `apps/desktop/assets/web/debug`、`release`，临时构建在本机 TEMP，独立 artifact 默认写入 `build/web-artifacts/<mode>/<id>`。成功前不删除旧资源；源码存在已跟踪文件修改时停止，不 reset 或 clean。未跟踪的缓存和本地产物保留在原位置，不进入提交快照。

共享盘开发使用短本地路径：

```powershell
./tool/run_windows.ps1 -Destination C:/si-web-serving -BuildWeb -WebBranch test_yz_2.3.8 -WebMode development

# 单独运行原有桥接测试 demo
./tool/run_windows.ps1 -Destination C:/si-web-serving -Demo
```

普通 Debug 可复用已生成资源；显式传入 WebBranch/WebCommit/WebMode 时始终构建。共享盘复制排除 Web 源码、Git 元数据、node_modules，随后通过清单校验和整目录替换同步已有 Debug 业务资源。源包缺失但本地有旧包时给出警告，需 BuildWeb 才能更新。复制记录仅供构建使用的 build-source-context.json，后续本地脚本可读取真实 Git 仓库位置。此文件不进入安装包。业务资源更新后须完整停止并重新运行，热重载与页面刷新不执行 CMake 复制。

正式打包在本地工作区执行，网络盘构建限制沿用既有规则：

```powershell
C:/si-web-serving/tool/package_windows.ps1 -Architecture arm64 -WebBranch test_yz_2.3.8 -WebMode production -PortableOnly

# 同一次流水线复用已经构建并校验的资源
C:/si-web-serving/tool/package_windows.ps1 -Architecture arm64 -PrebuiltWebDirectory C:/artifacts/web-release -PortableOnly
```

不指定 PortableOnly 时生成安装器和便携包。新增 `-BuildMode debug|release`（默认 release）；模式写入安装器、便携包文件名和 package-version.json。Debug 默认 Web development，Release 默认 production；两者分别刷新对应 assets。SkipBuild 只复打包已有二进制，不能同时传入新的 Web 构建参数；该路径也校验包内资源清单及应用模式。

裸 `flutter build windows --release` 不自动执行 npm。正式发布通过 package_windows.ps1；CMake 会拒绝缺少 Release 资源的构建。

## 资源和校验

Flutter 的 `assets/web/` 声明继续保留原 demo，不包含其普通深层目录。Windows CMake 在 Flutter assets 安装之后，清理输出包 Web 根目录，再将选定模式业务资源完整递归复制到 `data/flutter_assets/assets/web/<mode>`。正式 Debug/Release 包都只包含自己的资源，无另一模式和 demo；本地 Debug 未准备业务资源时仍可用 demo。

该实现无需修改源 pubspec 或生成临时 pubspec，适用于当前服务直接读取磁盘文件的方式。资源不依赖 Flutter AssetManifest，后续若改用 rootBundle，需要另行生成完整 manifest。

每份资源包含 web-build.json，记录 Web SHA、应用 SHA、mode、入口路径、Node/npm 版本、锁文件摘要、资源逐文件摘要及总摘要。脚本校验完整文件集合，额外旧 hash 文件和缺失/篡改文件都会失败。

```powershell
node tool/web_assets.cjs verify --mode release --artifact C:/artifacts/web-release
```

CI 的 Web job 只构建一次，两种架构下载同一 artifact。universal 合并核对版本、Web SHA、环境身份和资源摘要。私有 submodule 可配置只读 `WEB_REPO_TOKEN`；默认 token 是否能读 Web 仓库取决于仓库权限。

## 运行行为

默认进入 `http://localhost:<成功端口>/interpreter`。首次 Release 从 8081 开始，Debug 从 18081 开始；记录位于 LOCALAPPDATA/SimultaneousInterpreter/runtime/<mode>/<resource-profile>/web-server.json。运行时持有监听，正常退出释放 socket，下一次优先复用记录；占用时递增。

业务窗口共享主 engine 的 HTTP 服务，各自保留独立 WebView 和桥接会话。默认相同 native mode/环境仅启动一个应用实例；第二次启动唤回主窗口。Debug/Release WebView 用户目录隔离。

宿主动态加入的 localStorage 兼容层在 Web 模块执行前恢复状态，以同步请求持久化 setItem/removeItem/clear，数据由 Windows DPAPI 加密。该实现不修改 Web 源码，但有同步 I/O 开销；直接属性赋值及 IndexedDB 不纳入迁移范围。详细运行边界见 [本地服务](web-server.md)。

## 验证记录（2026-11-13）

- 手工提供的 Web 仓库：test_yz_2.3.8，SHA `151a105ac2af55b3610745e2f5bc6a3b86962f91`。Debug/development、Release/production 均在隔离检出中完成 npm ci 和 Vite 构建；原仓库已跟踪文件 diff 为空，已有未跟踪 src-tauri 产物保留。
- Release 资源 219 个文件，总摘要 `d01170d79dd012818021dbf957258d9350c9fbdac8b2ceba65648ff97b137ce2`。包内文件集合和摘要通过校验，最终 Web 根目录仅有 release，无 Debug/demo。
- 统一 `dart run tool/check.dart` 通过；最终增补的服务/存储回归共 12 项通过。存储脚本通过 Node 执行验证，覆盖启动恢复、逐键持久化、写失败和 sessionStorage 隔离。
- Windows ARM64 Debug、Release 原生构建通过。双窗口托盘/恢复与 JS 参数回传通过；真实平台通道、服务共享、DPAPI 加密及注销状态测试通过。
- Release 真实进程连续启动验证：首次 8081，重启仍为 8081，外部独占监听 8081 后自动使用 8082，三次均正常退出。匿名业务 HTML 返回 403，会话导航与 cookie 刷新在 HTTP 测试中通过。
- 产物：`C:/si-web-serving/dist/web-serving-validation/simultaneous-interpreter-0.1.0+1-windows-arm64-portable.zip`。进程测试报告：`C:/si-web-serving/build/packaged-web-smoke-verified/report.json`。

本机验证范围为 ARM64 便携包；x64、universal 和 GitHub CI 流程已接入，但未在本次本机环境运行。未以真实账号验收后端会议、支付及全部音视频业务。

进程级测试可复用以下命令，测试会复制 bundle 到新的隔离目录，使用独立用户数据，正常退出各测试进程：

```powershell
./tool/test_packaged_web_runtime.ps1 -Bundle C:/path/to/runner/Release -OutputDirectory C:/new-test-output
```
