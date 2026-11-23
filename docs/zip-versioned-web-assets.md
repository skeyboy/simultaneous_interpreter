# ZIP 内置资源与按安装版本解压方案

日期：2026-11-23。本文取代旧方案直接服务安装目录散文件的行为；历史故障与 Jenkins #18 验证记录仍见 asset-update-diagnosis.md。

## 交付与版本约定

Web 源码仍按固定 SHA 在隔离工作区构建。每次 Web 构建清理 Web artifact 缓存并禁用产物复用，清除本模式旧 assets 输出，然后执行 npm/Vite；双架构复用同一次构建的已验证原始 artifact。npm 下载缓存不是业务资源缓存，不清除用户数据、Web 源码或其他项目。

构建成功后生成 `assets/web/<mode>/web.zip` 与 `web-build.json`。ZIP 根目录直接包含 index.html、static/assets 等资源及原始清单，无额外 dist 目录。外部清单增加 packageFormat、archiveSha256、archiveBytes，用于核对 ZIP；既有 resourceSha256 仍表示完整解压内容集合。CMake 仅复制 ZIP 与外部清单，禁止再携带该模式的散文件。

正式打包将 ZIP 摘要与内容摘要同时绑定到应用，应用版本沿用现有递增 version+build 分配器；同版本重打但 ZIP 内容不同仍分配独立资源目录。Debug/Release 及资源环境分别隔离，不把 Jenkins 构建编号当作应用版本。

安装器不以管理员身份向用户缓存解压，也不在安装界面启动 HTTP 服务。安装完成后的应用首次启动，读取原生可执行文件 version/build，在当前用户 LOCALAPPDATA 下准备资源：

客户端目录管理与 ZIP 解压全部使用 Flutter 宿主中的 Dart（`archive` 库及 `dart:io`），解压在 Dart isolate 中执行，避免长时间阻塞界面。不得调用 PowerShell、外部 unzip 或安装器脚本执行客户端解压。Windows 原生通道仅提供实际安装版本；构建机器上的 ZIP 生成由 Node 工具完成。

ZIP 从实际 EXE 旁的 `data/flutter_assets/assets/web/<mode>/web.zip` 使用 Dart 文件流读取。CMake 负责将这两个资源文件复制到 Flutter assets 的安装目录；运行时不依赖 Flutter AssetManifest 的递归枚举，也不使用 rootBundle 一次性加载完整大 ZIP。

```text
SimultaneousInterpreter/web/<mode>/<profile摘要12位>/<version+build>/<ZIP摘要前16位>/content/
```

缩短目录标识以控制 Windows 路径长度，完整 ZIP 摘要仍用于校验。不存在的父目录先递归创建；不同版本不混写。服务映射到 content 目录，入口保持 `http://localhost:<实际端口>/interpreter`。浏览器身份按资源内容派生，并附加实际 EXE 路径摘要以隔离不同安装目录的 WebView 进程；同路径升级不影响其稳定性。端口和登录设置使用稳定业务 profile。

## 构建和启动流程

```mermaid
flowchart TD
    A[提交源码并固定 Web SHA] --> B[清 Web 产物缓存和本模式旧 assets]
    B --> C[npm/Vite 全新构建或接收本次冻结的原始 artifact]
    C --> D[验证散文件清单并生成新 ZIP]
    D --> E[生成 ZIP 摘要与外部清单]
    E --> F[Flutter 编译绑定双摘要，CMake 复制 ZIP 与清单]
    F --> G[打包并安装完整应用]
    G --> H[首次或后续启动读取原生 version/build]
    H --> I[验证 ZIP 字节及 EXE 绑定摘要]
    I --> J[递归创建版本目录并取得资源锁]
    J --> K{已解压内容完整且匹配}
    K -->|是| L[复用版本目录]
    K -->|否| M[创建临时目录并安全解压]
    M --> N[验证全部文件与总摘要]
    N --> O[原子发布 content 目录]
    O --> L
    L --> P[共享静态服务映射 content]
    P --> Q[WebView 加载页面及 JS/CSS/Worker/WASM]
    I -->|失败| R[阻止启动并报告资源错误]
    N -->|失败| R
```

```mermaid
sequenceDiagram
    autonumber
    participant A as 应用启动
    participant N as 原生版本通道
    participant Z as assets ZIP 与清单
    participant D as 版本目录管理器
    participant S as 静态服务
    participant W as WebView
    A->>N: 获取实际 version/build
    N-->>A: 当前安装包完整版本
    A->>Z: 验证 ZIP 大小、SHA 与编译绑定
    A->>D: 准备模式、环境、版本和 ZIP 对应目录
    D->>D: 创建父目录并等待独占文件锁
    alt 当前 content 校验通过
        D->>D: 复用完整内容
    else 首次启动、上次解压中断或内容损坏
        D->>Z: 流式读取 ZIP
        D->>D: 检查路径、重复项、链接与展开大小
        D->>D: 解压到 pending 目录，校验原始资源清单
        D->>D: 发布完整目录，清理本次临时文件
    end
    D-->>A: 已验证 content 绝对路径及资源身份
    A->>S: acquire，映射已解压路径
    S-->>A: 实际本地服务 URI
    A->>W: 导航 interpreter
    W->>S: 请求页面与依赖资源
    S-->>W: 从当前版本 content 返回文件
```

## 完整性、并发与恢复

ZIP 校验在启动服务前完成，预期 ZIP 摘要由 EXE 提供。解压拒绝绝对路径、上级目录、Windows 特殊路径、符号链接和重复文件，限制文件数量和总展开大小，避免路径越界与无限展开。ZIP 内原始清单逐文件验证，清单外文件、缺失文件和篡改文件均失败。

同一版本目录使用文件锁，避免多个 engine 同时解压。解压到随机 pending 目录；完整校验后才 rename 发布。已存在 content 必须通过完整校验才能复用；损坏内容在持锁状态下移除后重建，不允许静默改用其他旧版本。解压/校验失败只清理本次临时目录并报告错误。异常终止遗留的同资源 pending 目录在下次持锁时清理。

旧安装目录中的散文件由安装器现有 InstallDelete 清理；新安装包只提供 ZIP。历史版本解压目录暂不自动删除，以免删除其他仍运行版本的资源；卸载缓存清理不在本次实现中。用户设置与浏览器目录不属于构建清理范围。

## 实施及验证清单

实现顺序为 ZIP 工具与清单 → 打包/CMake → 安全解压与版本目录 → 宿主服务映射 → CI 和调试测试适配。验证必须覆盖 ZIP 互操作、清旧产物、双摘要绑定、目录缺失自动创建、复用、版本隔离、内容损坏重建、损坏 ZIP 拒绝、危险路径拒绝、并发准备、失败清理，以及完整 Windows 构建后的本地服务启动。

旧 `PrebuiltWebDirectory` 可接收原始 artifact 或新 ZIP 资源对，均需完整校验后安装。直接散文件服务仅保留显式外部目录和 demo 调试路径，正式内置业务入口必须从 ZIP 准备目录。

## 实施结果与复现

已实现于 `versioned_web_bundle.dart`、`desktop_runtime.dart`、`web_zip.cjs` 与打包/CMake 流程。外部清单使用 `packageFormat=zip-v1`，保持原始内容清单 schemaVersion=1；原始 artifact 仍供同一次双架构任务冻结复用，安装 assets 一律转换为 ZIP 资源对。旧散文件二进制不能用 SkipBuild 直接重打为新格式，需完整重新编译。

```powershell
# 本地短路径工作区完整构建；版本由既有分配器生成新的 build
./tool/package_windows.ps1 -Architecture arm64 -BuildMode release -ReleaseVersion 2.3.8 -PrebuiltWebDirectory <本次已验证的Web产物目录> -BuildOnly -RepairDependencies

# 实际 EXE：首次解压、目录损坏重建、端口复用及冲突回退
./tool/test_packaged_web_runtime.ps1 -Bundle <runner/Release目录> -OutputDirectory <新的测试目录> -InitialPort 41200 -ShutdownTimeoutSeconds 45
```

2026-11-23 本地验收结果：

| 检查 | 结果 |
| --- | --- |
| Dart 解压/版本目录与既有内容校验 | 9 项通过，包括目录创建、Unicode 子目录、版本/内容隔离、损坏与缺失修复、中断 pending 清理、错误摘要、非法路径和跨 isolate 并发 |
| 静态检查 | 修改的 Dart 文件 analyze 无问题，涉及 PowerShell 脚本语法通过 |
| 构建工具 | Web 资源清单/ZIP 校验、清缓存后全新源码构建集成、旧 ZIP/旧 chunk 清理、调试同步、打包预检及 Jenkins 合并来源回归通过 |
| 真实构建 | ARM64 Release `2.3.8+21`，业务 assets 目录仅有 web.zip 与 web-build.json；Windows 构建及原生依赖审核通过 |
| 验证载荷 | 复用已校验的 gray 原始 artifact，Web SHA `00aae79d36a8178c978740461dbacc2a6a5f50de`；229 个资源文件 |
| ZIP 身份 | 49,804,952 字节，SHA-256 `595c54b9915e21e6eb1c3899cf3ee9bfbed36e472fdfcb6c953a1cb6c0a124a8` |
| 版本目录 | `C:/si-zip-runtime-21/userdata/SimultaneousInterpreter/web/release/d823bea18a66/2.3.8+21/595c54b9915e21e6/content` |
| 实际运行 | 首次解压成功；人为损坏 content 后重启自动修复且通过完整清单验证；端口首次/复用为 41200，占用后使用 41201；匿名业务 HTML 为 403 |
| 图表 | 本文流程图与时序图均通过 Mermaid 解析 |

实际运行报告保存在本机 `C:/si-zip-runtime-21/report.json`。本次验收是本地 ARM64 Release 构建和真实进程运行，未生成新的发布安装器、未重跑 Jenkins；此前 Jenkins #18 仍对应旧散文件交付方案，不能作为本 ZIP 方案的新发布记录。

后续 Jenkins 发布前必须更新不可变工具快照，再选择包含本次实现的应用 SHA：resolve 会用已部署 tool 覆盖应用 checkout，只更新 APP_REF 不足以启用新 ZIP 打包脚本。主任务构建一次新 Web 产物，两个架构分别生成 ZIP 后比较 archiveSha256；附加的损坏重建验证已纳入子任务原有 runtime-validation 路径。
