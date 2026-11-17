# Windows 打包前置检查与统一处理

## 流程

```mermaid
flowchart TD
  A[凭据与源码检出] --> B[依赖与能力预检]
  B --> C{预检通过}
  C -->|否| D[JSON 报告和原始日志：修复建议]
  C -->|是| E[准备或验证 Web artifact]
  E --> F[计算实际源路径预算]
  F --> G[代码生成 / 测试 / Flutter 构建]
  G --> H[独立短目录暂存]
  H --> I[模式 / 版本 / PE / CRT / Web 摘要审计]
  I --> J[Inno 编译：完整日志]
  J --> K[安装器 / ZIP / SHA-256 / 元数据]
```

CI 的 Web、架构构建和 universal 三类任务均有前置检查。单架构和通用打包脚本
本身也调用同一个检查组件，直接从命令行打包不依赖 CI 才能发现问题。
预检不占用正式 build 编号；通过后才分配编号并开始构建。

## 问题与处理矩阵

| 场景 | 检测和处理 |
| --- | --- |
| 私有 Web 仓库无权限 | 独立检出与 WEB_REPO_TOKEN 配置检查；凭据由仓库管理员配置，不复制开发机 token |
| 浅克隆缺少刚 fetch 的 SHA | 隔离构建目录显式从本地源仓库 fetch 目标 SHA |
| Windows 短路径/大小写 | Git 目录所有权比较使用文件系统真实路径，保留标记和符号链接检查 |
| PowerShell 模块不一致 | CI 统一 pwsh，检查入口优先 PowerShell 7；预检检查所需 cmdlet |
| Node/npm/Flutter/Dart 不兼容 | 对照 Web 配置检查 Node/npm，检查 Flutter 最低版本和 Dart 目标 ABI；不自动替换 SDK |
| NuGet 缺失、过旧或下载缓存损坏 | 解析 exe 版本元数据，兼容中文 CLI；显式修复模式可下载并验证微软签名的固定版本 |
| VS、CMake、目标工具链或 Windows SDK 缺失 | 检查安装与版本，实际编译链接 C++20、WinRT 和 Windows 库，并验证输出 PE 架构 |
| VC 运行库缺失或架构错误 | 构建前检查目标 CRT 文件和 PE 架构；打包后继续审计实际依赖和 Debug CRT |
| Inno 缺失/过旧/无法工作 | 显式修复模式复用或安装兼容编译器；用含中文文件名的最小资源实际编译安装器 |
| WebView2 引导程序缺失/过期/损坏 | 构建前使用现有签名校验缓存；只接受有效微软签名；下载失败不以旧缓存冒充成功 |
| 工作区/暂存目录是网络盘、不可写或空间不足 | 原生构建必须本地；检查暂存与输出写权限、暂存盘空间；给出路径/空间修复建议 |
| 应用占用 exe / 同工作区并行打包 | 构建前检查输出文件和打包锁；提示关闭应用或使用独立检出，不结束用户进程 |
| Inno 源文件路径超过限制 | 暂存改为 RUNNER_TEMP/TEMP 下的独立短目录，支持 StageRoot；预检和构建前按资源清单预算路径，实际暂存后再检查全部文件 |
| ZIP 损坏、越界/链接/重复目标 | 在展开之前检查包结构、目标路径、链接和重复项；继续保留展开后的完整校验 |
| 两种架构版本或模式不同 | 预先读取 ZIP 内 package-version.json，与根目录命名及成对版本比对 |
| 安装器编译失败 | 保存完整 *.inno.log，异常附带日志路径和末尾真实错误，避免只显示汇总异常 |

检查结果为 `pass`、`error` 或 `blocked`。独立错误会汇总报告；依赖某个失败检查的
后续探针标记为 blocked，避免把一个缺失组件扩散成多条误导性报错。

## 命令

```powershell
# 环境和能力检查，不执行 Flutter 构建
./tool/check_windows_package.ps1 -Architecture arm64 -BuildMode release `
  -PrebuiltWebDirectory C:/artifacts/web-release -RepairDependencies

# 单架构打包入口同样提供只检查模式
./tool/package_windows.ps1 -Architecture arm64 -PreflightOnly `
  -PrebuiltWebDirectory C:/artifacts/web-release

# 本地有很长的 TEMP 路径时，显式选择可写的短目录
./tool/package_windows.ps1 -Architecture arm64 -StageRoot C:/si-stage `
  -RepairDependencies -PrebuiltWebDirectory C:/artifacts/web-release

# 仅检查通用包所需环境和两个输入包；不要求 Flutter/VS/NuGet
./tool/check_windows_package.ps1 -Operation universal -Architecture universal `
  -InputPackages C:/packages/x64-portable.zip,C:/packages/arm64-portable.zip
```

`-RepairDependencies` 只处理 NuGet 和 Inno 等支持的工具依赖；不更改全局 PATH，
不重装 Flutter/Visual Studio，不重置用户 Web 源码，不关闭调试应用。
`-ExportCiPaths` 只通过 GitHub 的 GITHUB_PATH 向后续步骤发布工具目录。
WebView2 缓存沿用现有签名和时效策略。

`-SkipBuild` 复打包不检查 Flutter/C++ 构建 SDK；仍检查实际需要的 Node、CRT、
安装器和运行文件。`-PortableOnly` 不要求 Inno/WebView2 安装引导；`-BuildOnly`
不要求安装器或暂存用的 CRT；universal `-ValidateOnly` 不编译安装器。

## 路径与日志

此次 CI 中实际失败的源文件路径长度为 272。原前缀包含完整工作区、
build/windows-package、32 字符 ID 和包名；Inno 6.7.1 在读资源时失败。
现在暂存放在短目录，源路径预算限制为 240 字符，超限会在 Flutter 编译前提示
选择短 StageRoot，而不是等待 Inno 压缩到该文件才失败。

默认报告位于 `build/package-preflight/<operation>-<architecture>-<mode>.json`。
同目录保留 C++ 和 Inno 能力探针日志；正式安装器日志写入输出目录的
`<package>.inno.log`。CI 即使失败也上传 `packaging-diagnostics-*` artifact。
报告不包含 token、完整环境变量或签名私钥。

已有 Web 摘要、版本、架构、AOT、PE 导入和运行库审计继续执行，预检不替代最终产物检查。

## 回归

`tool/test_package_preflight.ps1` 覆盖实际 272 字符 CI 路径、短目录、中文/空格/方括号、
非法路径、损坏 ZIP、成对版本/模式、错误 Node 版本、聚合报告、工作区锁、
SDK 无关的复打包及保留编译器 stderr。
真实工具检查还应运行 C++20 和 Inno 探针，再复用已有原生产物执行一次单架构/通用重打包。
