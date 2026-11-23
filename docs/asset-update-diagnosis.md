# Asset 更新不生效：诊断与版本加载

> 后续架构已改用 assets ZIP，由 Flutter/Dart 按安装版本解压并映射本地静态服务。当前实现见 [ZIP 版本资源方案](zip-versioned-web-assets.md)；本文保留前一版根因、流程与 Jenkins #18 验收记录。

日期：2026-11-23

本次补充：更新到安装执行全流程、3 张流程图、3 张时序图与故障恢复/验收记录。代码修复基线为 `0326dea`；本文图表描述该基线及现有更新模块行为，不表示新安装器已经发布。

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

```mermaid
flowchart TD
    A[提交 Web 与宿主代码] --> B[选择模式、环境、分支或固定 Web SHA]
    B --> C[解析实际 Web SHA，分配应用 version/build]
    C --> D[隔离检出与 npm/Vite 构建，或验证后复用缓存]
    D --> E[生成 artifact 与 web-build.json]
    E --> F[验证文件集合与摘要，整包替换 assets/web/mode]
    F --> G[Flutter 编译，绑定 WEB_RESOURCE_SHA256]
    G --> H[CMake 清输出目录并递归复制选定模式资源]
    H --> I[校验二进制版本、架构、依赖与包内资源]
    I --> J{交付方式}
    J -->|调试| K[完整停止旧进程后 flutter run]
    J -->|便携包| L[解压到干净目录并运行完整 bundle]
    J -->|安装版| M[生成 Inno 安装器及发布元数据]
    M --> N[手动运行或应用内下载后启动安装器]
    N --> O[检查系统与 WebView2，关闭占用进程]
    O --> P[删除安装目录旧 Web 树，写入完整应用文件]
    P --> Q[安装结束后启动应用]
    K --> R[启动验证清单、文件内容及 EXE 绑定摘要]
    L --> R
    Q --> R
    R --> S{验证通过}
    S -->|否| T[报告启动错误，停止加载业务资源]
    S -->|是| U[按内容版本选择 WebView 目录]
    U --> V[主 engine 启动本地 HTTP 服务并恢复业务状态]
    V --> W[WebView 加载 interpreter 与 JS/CSS/Worker/WASM]
```

业务页面使用磁盘 HTTP 服务，不从 `AssetManifest` 解包，也不把业务资源复制到 AppData 后重复使用。AppData 保存浏览器数据、端口和业务状态；因此清 Flutter rootBundle 缓存不是这里的通用修复。

## 从资源更新到安装执行的完整流程

本节按当前实现描述，发布上传由实际发布流程完成。资源修复不等于已经发布新安装器；必须重新构建宿主，客户端安装该完整包后才获得摘要绑定和浏览器版本隔离能力。

### 1. 更新代码、构建与发布

Web 改动先提交到目标分支或固定 SHA。宿主与 Web 是两个仓库，需要分别记录提交；应用版本、Web 版本字符串与资源摘要不能互相替代。`package_windows.ps1` 先执行预检并分配 version/build，随后解析并构建 Web 资源。在线构建先 fetch；显式离线构建必须提供本地存在的完整 SHA。`PrebuiltWebDirectory` 走完整校验，不重新拉取或编译。

```mermaid
sequenceDiagram
    autonumber
    participant D as 开发者或 CI
    participant P as Windows 打包脚本
    participant B as Web 构建工具
    participant G as Web Git 与构建缓存
    participant F as Flutter 与 CMake
    participant I as Inno 编译器
    participant C as 发布服务与 CDN
    D->>P: 选择版本、架构、模式及 Web 输入
    P->>P: 预检、分配 build、取得工作区打包锁
    P->>B: build_web 或安装预构建 artifact
    alt 从 Web 源码构建
        B->>G: fetch 并解析目标完整 SHA
        B->>G: 按 SHA、环境与工具身份查询缓存
        alt 缓存通过完整校验
            G-->>B: 已验证 artifact
        else 无有效缓存或禁用缓存
            B->>B: 隔离检出、npm ci、执行 Vite 或指定脚本
            B->>B: 生成逐文件摘要与 web-build.json
        end
    else 复用预构建资源
        B->>B: 验证 artifact 模式、身份与完整文件集合
    end
    B->>B: 整包替换 assets/web/mode，移除旧 chunk
    B-->>P: Web commit、resourceSha256、清单
    P->>F: 编译应用并传入 WEB_RESOURCE_SHA256
    F->>F: 清理输出 Web 根目录，递归复制选定模式资源
    F-->>P: EXE、helper、DLL、data 与模式元数据
    P->>P: 校验清单一致性、应用版本、模式、架构与依赖
    P->>P: 新建 staging，补运行库与 package-version.json
    opt 生成安装版
        P->>I: 完整 bundle、版本、架构、WebView2 引导程序
        I-->>P: setup.exe
    end
    P-->>D: 便携 ZIP、可选安装器、摘要及 result.json
    opt 双架构通用安装器
        D->>P: 合并 x64 与 ARM64 便携包
        P->>P: 核对应用版本与 Web 内容身份一致
        P->>I: 按机器架构选择安装载荷
        I-->>D: universal setup.exe 及发布记录
    end
    D->>C: 上传最终安装器并更新版本检测信息
    Note over D,C: 若启用严格模式，先完成安装器签名，再生成签名清单并发布
```

双架构构建应复用同一份 Web artifact，不能让两次独立 fetch 取到不同提交。发布记录至少保留应用完整版本、模式、架构、宿主 SHA、Web SHA、resourceSha256、安装器文件名和最终文件 SHA-256。单架构与通用包现有 `.result.json` 记录部分身份，宿主 SHA 应同时关联 CI 构建记录或 Web 清单；安装器再次签名后，其文件摘要必须重新计算。

`-BuildOnly` 在构建和验证后结束，`-PortableOnly` 不生成安装器，`-SkipBuild` 只重新包装现有二进制；三者不表示已经完成发布。便携 ZIP 不能交给自动安装通道执行，也不要覆盖解压进混有旧资源的目录。

### 2. 应用内检测、下载与安装门禁

Web 检测发布版本后调用 `appUpdate({url,key})`；主 engine 的更新服务接管任务，页面刷新不会取消下载。默认 URL 模式按下载内容记录本地摘要；严格模式才使用服务端签名清单并执行已配置的安装器签名验证。两种模式都要通过下载 URL 策略，且都不是仅凭进度到 100% 就直接退出旧应用。

```mermaid
flowchart TD
    A[Web 获取原生版本、架构与更新能力] --> B[Web 向发布服务检测新版本]
    B --> C[主业务窗口提交 url/key，严格模式另传签名清单]
    C --> D[更新服务校验请求、任务身份及安装能力]
    D --> E{同目标或已有活动任务}
    E -->|同目标下载中或已交接| F[返回已有任务状态，避免重复执行]
    E -->|同目标暂停或失败| G[使用新 URL 恢复并重验已有文件]
    E -->|新目标| H[按模式处理旧任务、检查空间并创建任务]
    G --> I[下载到任务目录的 part 文件，持久化进度]
    H --> I
    I --> J{下载结果}
    J -->|可恢复中断或 URL 过期| K[有限重试，或保存 paused/failed 等待恢复]
    K --> G
    J -->|完成| L[校验长度与摘要，按策略验签并改为完整文件]
    L --> M[检查 exe 扩展名、MZ 文件头与安装模式]
    M --> N{业务门禁是否忙碌}
    N -->|业务忙碌| O[保留文件与 APP_BUSY，每两秒重试]
    O --> N
    N -->|允许安装| P[preparingInstall，再次校验文件与业务门禁]
    P --> Q[交给原生 helper，等待安装器启动信号]
    Q --> R{安装器启动成功}
    R -->|否| S[报告失败并保留旧应用，允许主动重试]
    R -->|是| T[持久化 installerLaunched，退出全部窗口和引擎]
    T --> U[用户完成可见安装向导]
```

图中“按模式处理旧任务”有明确边界：默认 URL 模式可自动替换尚未交接的旧目标；严格模式出现冲突时需按任务接口取消或重试。已经由真实安装器接管的任务不能自动再开第二个安装器。同目标身份在 URL 模式下忽略短期授权 query，但仍比较目标版本与下载对象；短期下载 URL 不写入任务状态。

### 3. 下载完成到旧进程退出的时序

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant W as Web 页面
    participant S as 主 engine 更新服务
    participant C as CDN
    participant N as Windows 原生通道
    participant H as 缓存目录中的 helper
    participant I as 可见安装器
    W->>S: appUpdate(url,key)
    S-->>W: 快速返回 taskId
    S->>C: 流式下载，恢复时按 Range 与对象身份续传
    loop 下载期间
        C-->>S: 文件分片
        S-->>W: 下载进度与任务状态
        S->>S: 写 part 与持久化检查点
    end
    S->>S: verifying，长度与摘要校验，按策略验签
    S->>S: readyToInstall，检查 EXE 与安装能力
    loop APP_BUSY 时每两秒检查
        S->>N: 查询业务门禁
        N-->>S: 忙碌或空闲
    end
    S->>S: preparingInstall，再校验包与门禁
    S->>N: handoff，传路径、摘要与验证策略
    N->>N: 复制 helper 到任务目录，取得安装锁
    N->>H: 启动 helper，受限继承句柄并通过管道传任务
    H->>H: 重验 SHA-256，按策略验签，保持安装包只读句柄
    H->>I: 创建可见向导，传 APPUPDATE 与日志参数
    opt 系统要求提权
        I-->>U: Windows 权限提示
        U->>I: 授权或取消
    end
    alt 校验失败、创建失败或启动阶段取消
        H->>H: 写 result.json，退出且不发送 ready
        N-->>S: helper 退出或启动错误
        S-->>W: failed 与原因，旧应用继续运行
    else 安装器启动检查通过
        H-->>N: 设置 ready 事件
        N-->>S: handoffStatus 为 true
        S->>S: 持久化 installerLaunched
        S->>N: 请求真正退出全部应用
        N->>N: 清理窗口、引擎与服务，结束旧进程
        H->>H: 最多等待父进程退出 60 秒
        Note over H,I: helper 就绪仅代表安装器启动，不代表文件安装完成
    end
```

原生启动过程异步轮询，Dart 最多等待 helper 就绪 60 秒；这与 helper 等旧进程退出的 60 秒是两个独立阶段。helper 不强杀旧应用；父进程未按时退出时写 `APP_EXIT_TIMEOUT` 并结束等待，这不等同于自动撤销已打开的安装器。

### 4. 安装器实际执行、结果与重启

安装器是可见 Inno Setup 向导，不传 `/SILENT` 或 `/VERYSILENT`。应用内更新参数为 `/APPUPDATE=1 /NORESTART /NORESTARTAPPLICATIONS /RESTARTEXITCODE=3010 /LOG="<任务目录>/install.log"`。`APPUPDATE=1` 使安装器跳过自身的应用启动项，避免与 helper 重复拉起。

```mermaid
flowchart TD
    A[用户操作安装向导] --> B[核对系统版本与 CPU 架构]
    B --> C[选择或确认当前安装目录]
    C --> D{存在 WebView2 Runtime}
    D -->|否| E[运行 Microsoft 引导程序并再次检测]
    E --> F{依赖准备成功}
    F -->|否| X[阻止继续安装并显示原因]
    F -->|是| G[处理应用文件占用]
    D -->|是| G
    G --> H[InstallDelete 删除当前目标架构的旧 Web 根目录]
    H --> I[递归写入完整 EXE、helper、DLL 与 data]
    I --> J[写入当前图标与快捷方式，处理旧名称快捷方式]
    J --> K[安装器结束并返回退出码]
    K --> L{由谁启动安装器}
    L -->|手动安装| M[按向导的启动选项运行应用]
    L -->|应用更新 helper| N{退出码}
    N -->|0| O[记录 completed，删除成功下载包与 part]
    N -->|3010| P[记录 awaitingRestart，清成功包，等待系统重启]
    N -->|2 或 5| Q[记录 cancelled，保留下载包]
    N -->|其他| R[记录 failed，保留下载包]
    O --> S[释放更新锁并尝试启动原可执行文件路径]
    Q --> S
    R --> S
    S --> T[应用启动后核对实际版本、安装结果与资源]
```

默认安装根目录为 `%LOCALAPPDATA%/Programs/SimultaneousInterpreter`，Debug 为 `SimultaneousInterpreterDebug`，两者 AppId 独立。单架构的可执行文件位于安装根目录；universal 安装器根据本机架构选用 `bin/x64` 或 `bin/arm64`。资源路径始终相对于**实际运行 EXE**：`data/flutter_assets/assets/web/<mode>`；不能一律检查安装根目录下的 data。

应用内升级应保持原安装目录和布局，因为 helper 重启的是交接时的原 EXE 路径。用户在向导中改装到别处、从单架构迁移到通用包布局或反向迁移，不属于当前自动更新支持范围；可能出现新包安装成功但 helper 仍拉起旧路径的情况。

helper 等待安装器退出，关闭安装包句柄后，成功或需系统重启才删除下载包。退出码为 0、取消或失败时均会尝试拉起原 EXE 路径；取消/失败后的应用是否可运行取决于安装器最终保留的文件。3010 时不立即拉起应用，也不强制自动重启系统。创建安装器失败的路径发生在旧应用退出前，因此旧应用继续运行；与向导启动后的取消是两个阶段。

这里的覆盖安装不是多版本目录加原子指针切换，也没有实现应用级自动回滚。遇到异常中断不能把 `completed` 以外的结果当作已成功升级；应保留日志并用完整安装包修复。

### 5. 安装后启动与新资源生效的时序

```mermaid
sequenceDiagram
    autonumber
    participant H as helper 或手动启动入口
    participant A as 新应用主 engine
    participant T as 更新任务缓存
    participant B as 安装目录的资源包
    participant V as WebView2 环境
    participant S as WebRuntimeHost 与 HTTP 服务
    participant P as 宿主稳定业务存储
    participant W as 业务 WebView
    H->>A: 启动实际安装路径下的 EXE
    A->>T: 恢复更新任务，读取 result.json 与实际 version/build
    A->>A: 匹配为 installed；仅安装成功为 installationCompleted
    A->>T: 清理成功任务遗留包，保留结果和日志
    A->>B: 读取 web-build.json，核对模式与 EXE 绑定摘要
    A->>B: 枚举文件集合并流式验证逐文件 SHA-256
    alt 资源缺失、残留、篡改或与 EXE 不匹配
        A->>A: 停止业务资源加载并报告错误
    else 资源验证通过
        A->>A: 由稳定 profile 与内容摘要派生 browserProfile
        A->>V: 创建或复用当前内容版本的用户目录
        A->>S: acquire，携带实际资源目录与稳定业务 profile
        S->>P: 恢复 DPAPI 业务状态与历史端口
        S->>S: 绑定端口、验证 readiness、保存成功端口
        S-->>A: 当前 localhost URI 与宿主会话参数
        A->>A: 配置内容 URI，记录目录、Web SHA、摘要与 browserProfile
        A->>W: 设置同一环境并导航到 interpreter
        W->>S: GET interpreter
        S-->>W: no-store HTML 与宿主状态恢复脚本
        W->>W: 在业务模块执行前恢复 localStorage
        W->>S: 请求 JS、CSS、图片、Worker、WASM 等
        S-->>W: 从已验证磁盘目录返回对应文件
        W->>A: 页面桥接就绪
    end
```

服务就绪日志在 URI 配置后写入，页面桥接 ready 在页面加载后发生，二者是不同观察点。资源摘要改变会启用新的浏览器目录，旧版本 Service Worker 无法进入该目录；稳定业务状态仍通过独立 DPAPI 存储恢复。

更新任务的 `installed` 只确认原生 version/build 匹配，`installationCompleted` 只确认安装器成功；它们都不替代资源加载、桥接及业务功能验收。新应用也可能在更新状态恢复后因资源校验失败而无法打开业务页。

### 6. 中断恢复、故障分支与验收记录

| 发生阶段 | 当前执行行为 | 恢复或核查方式 |
| --- | --- | --- |
| fetch、构建、artifact 校验失败 | 停止本次构建，不以失败结果覆盖旧资源 | 修复输入后重新构建，确认期望 Web SHA |
| 下载进程被强杀 | 下次启动按实际 part 重算进度并恢复为 paused | Web 提供有效 URL 后 download/resume，不复用已过期授权 |
| 续传对象、长度或摘要不符 | 拒绝不一致文件；部分错误会清理损坏文件 | 重新获取正确下载对象，不能只改目标版本 key |
| 格式不支持、便携模式或业务忙碌 | 不交接；APP_BUSY 保留包并每两秒重试 | 选择正确 EXE 安装器、释放业务与安装目录占用 |
| helper 校验或安装器启动失败 | 不发送 ready，旧应用保留，报告原因 | 看任务错误与 result.json，修复后主动重试 |
| 向导取消或安装失败 | helper 写结果、保留包并尝试拉起原路径 | 用户确认后重试；启动恢复可能记录 readyToInstall 或 failed，见具体结果 |
| 安装需系统重启 | awaitingRestart，成功包可清理，不立即启动应用 | 用户完成系统重启后再核对实际版本 |
| 安装成功但版本不匹配 | installationCompleted，释放任务占槽 | 核对 Web key、原生版本和安装路径，不误报 installed |
| 新应用资源校验失败 | 阻止业务页加载，不自动回退旧资源 | 比较 EXE 绑定摘要和安装目录清单，用完整包修复 |
| 安装文件已成功但缓存删除被占用 | 标记 cleanupPending，有限重试或下次启动重试 | 保留 result.json/install.log，失败或取消的包不按成功包清理 |

完整验收记录应串起以下证据：发布的应用版本与 Web SHA → artifact 的 resourceSha256 → 安装器最终 SHA-256 → 实际安装路径与 install.log/result.json → 新进程实际 version/build → 启动日志的目录、摘要及 browserProfile → 特定更新资源的请求和页面行为。仅看到下载 100%、安装向导结束或更新任务 installed，都不足以确认特定资源已经生效。

更新接口与更细的恢复约定见 [更新模块说明](../packages/app_update/README.md)，断点续传问题见 [下载恢复调查](update-resume-investigation.md)，安装包选项见 [Windows 打包说明](windows-packaging-and-size.md)。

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

文档补充验证：6 张图均通过 Mermaid 解析，3 份涉及文档的代码围栏与本地文件链接检查通过；安装交接、退出码及启动顺序已对照 `service.dart`、`native_app_update.dart`、`update_channel.cpp`、`update_helper.cpp`、`installer.iss` 和宿主启动代码核对。本次仅修改文档，没有执行真实安装。

## Jenkins 实际打包与安装验证（2026-11-23）

后续执行已完成打包和隔离安装，更新此前“未生成新 EXE”的验证范围。修复先推送到 GitHub 分支 `codex/fix-versioned-web-assets`，再参照 [Jenkins #15](http://192.168.0.37:18080/job/simultaneous-interpreter/15/) 的参数执行 [Jenkins #18](http://192.168.0.37:18080/job/simultaneous-interpreter/18/)，最终结果为 **SUCCESS**。

| 身份 | 本次实际值 |
| --- | --- |
| 应用源码 | `5dcb706250420041aefc2437d12ef57aa3569d7b`，包含资源修复 `0326dea` |
| Web 参数 | `WEB_BRANCH=gray`、`BUILD_MODE=release`、`WEB_SCRIPT=build:gray` |
| 架构与版本 | `TARGET_ARCH=universal`、`APP_VERSION=2.3.8`；分配完整版本 `2.3.8+19` |
| Web 实际 SHA | `00aae79d36a8178c978740461dbacc2a6a5f50de`，本次解析的 gray 最新提交 |
| 资源内容 | 229 文件；`00009f2472fac00c9a7c4d18a950c9a7fc8771a421250d7ec3be8869e810f880` |
| CI 工具快照 | `b3156ad7ee83556ed35017ee3ef2907aa327dbabed875a52ddfb2b8849be2539` |
| 子流水线 | x64 #8、ARM64 #7，均 SUCCESS |
| 最终通用安装器 SHA-256 | `81a6bc3674c2c87b3751e8cea59a9b05854498301c5ab336f99981091ebad941` |

本次没有设置 SOURCE_BUILD=15，因为该选项会锁定旧应用 SHA，无法构建本次修复。复用的是 #15 的环境、模式、script、目标架构和应用版本参数，APP_REF 使用完整修复 SHA。最初排队的 #17 使用了短 SHA，已在执行前取消；有效打包和验收结果均属于 #18。

Jenkins 的 resolve 阶段会用管理员部署的工具快照覆盖应用 checkout 中的 tool。因此本次在旧工具快照基础上，仅叠加 Git 中已提交的相关修复脚本，生成新的独立快照并切换构建节点环境；没有修改旧快照，也没有将本地未提交的 Jenkins 配置改动混入打包。Jenkins 构建节点起初离线，启动 agent 并恢复连接后继续执行。

| 验证层次 | 实际结果 |
| --- | --- |
| 主流水线 | 统一分析、代码生成与测试通过；冻结相同 Web 输入交给两个架构 |
| 双架构实际产物 | x64 和 ARM64 的打包、内置 HTTP 资源启动、端口复用和冲突回退通过；本机 ARM64，x64 启动属于 Windows 模拟运行，非独立 x64 实机 |
| 通用安装器 | 流水线用独立 AppId 安装，确认只安装本机 ARM64 载荷；261 个文件与输入逐字节一致，并完成卸载 |
| 新 EXE 摘要门禁 | 正常包启动成功；额外旧文件、被修改入口、重新计算清单但不匹配 EXE 绑定摘要的包均被拒绝启动 HTTP 服务；恢复原包后重新启动成功 |
| 内容版本浏览器目录 | 正常及恢复原包的实际 WebView2 进程均使用预期的 `bundle-<hash>` 用户目录；不同内容派生不同身份另由单元测试验证 |
| 覆盖安装旧资源清理 | 同模板与归档载荷编译独立 AppId 安装器；首次安装后注入旧 chunk、旧模式目录并修改入口，再安装，旧资源被移除，261 个文件恢复为输入原始内容 |
| 安装后运行 | 对已安装载荷的隔离副本执行真实 EXE 启动；端口 40200 首次/复用成功，占用后使用 40201，匿名 HTML 返回 403；测试安装已卸载 |
| helper 生命周期 | ARM64 原生编译后 5 项 CTest 通过，覆盖握手、分段读取、测试安装器安装/重启、启动失败保留父进程和更新安全检查 |
| 下载交付 | 归档安装器 SHA-256 与发布记录一致；免登录下载链接 HTTP HEAD 返回 200，文件大小 62,954,580 字节 |

补充验证没有覆盖真实业务页面发起远程更新、人工点击正式安装向导、系统提权/系统重启、跨安装布局迁移及原生 x64 机器验收。helper 生命周期使用无副作用测试安装器；真实文件安装使用隔离 AppId 的同模板安装器；资源拒绝与浏览器目录验证使用归档应用 EXE 的隔离副本。没有替换用户当前正式安装。

结果与复现脚本已补充归档到 #18 的 `asset-validation/`，包括摘要、完整资源清单、测试脚本、覆盖安装日志和 CTest 日志：

- [补充验证汇总](http://192.168.0.37:18080/job/simultaneous-interpreter/18/artifact/asset-validation/summary.json)
- [真实 EXE 资源门禁报告](http://192.168.0.37:18080/job/simultaneous-interpreter/18/artifact/asset-validation/integrity-runtime/report.json)
- [覆盖安装报告](http://192.168.0.37:18080/job/simultaneous-interpreter/18/artifact/asset-validation/upgrade-install/report.json)
- [流水线通用包安装报告](http://192.168.0.37:18080/job/simultaneous-interpreter/18/artifact/artifacts/universal-install.json)
- [通用安装器下载](http://192.168.0.37:18080/downloads/18/simultaneous-interpreter-2.3.8%2B19-windows-universal-release-setup.exe)

本节是构建后追加的验收记录；其文档提交不是 #18 的应用源码提交，安装包的源码身份仍以上表完整 SHA 为准。
