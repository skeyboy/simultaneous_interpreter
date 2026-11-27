# Jenkins Windows 打包

主入口为 `simultaneous-interpreter` 参数化 Pipeline。`WEB_BRANCH`、`BUILD_MODE`、`WEB_SCRIPT` 分别控制 Web 分支、Flutter Debug/Release、实际执行的 npm script。Web 环境和应用模式独立；Release 可以携带测试环境 Web。启动固定使用内置 assets 的 loopback HTTP 服务，不接受外部启动 URL。

## Stage View 阶段看板

任务首页显示 Stage View，可按构建对比各阶段状态和耗时；左侧 **Full Stage View** 打开完整看板。主任务入口为 `http://192.168.0.37:18080/job/simultaneous-interpreter/workflow-stage/`。x64 和 ARM64 子任务也各自提供看板，主任务的 Build architecture pipelines 阶段汇总等待子任务的时间；子任务内部阶段需进入对应子任务查看。

`tool/jenkins/download-plugins.cjs` 将 `pipeline-stage-view` 列为显式安装项，并自动解析依赖、核验官方 SHA-256。2026-11-24 本机安装并动态启用 Stage View 2.41、pipeline-rest-api 2.41、pipeline-graph-analysis 254.v0f63a_a_447dca_；无需重启。已确认任务页的看板标记及 Full Stage View 入口、阶段 REST API 正常，第 29 次的 9 个阶段均可读取状态和耗时，插件加载失败列表为空。历史构建已有 stage 数据，无需重新打包即可查看。看板沿用 Jenkins 后台登录认证。

## 总流水线与多架构子流水线

| 任务 | 节点标签 | 职责 |
| --- | --- | --- |
| simultaneous-interpreter | windows-main | 解析参数与源码 SHA、统一分配版本、构建一次 Web、统一分析测试、冻结输入；调度并等待子流水线；校验、压缩合并、安装验证、发布与通知 |
| simultaneous-interpreter-x64 | windows-x64 | 下载指定父构建输入、校验 SHA-256、构建 x64 便携包、验证内置 Web 启动并归档；不构建 Web、不发送通知 |
| simultaneous-interpreter-arm64 | windows-arm64 | 对同一输入构建 ARM64 便携包及验证；不构建 Web、不发送通知 |
| refresh-web-build-options | windows-main | 更新 Web 分支及兼容 scripts 参数目录 |

参照[「增加 Windows EXE 多架构打包」](codex://threads/01a1c4ce-3924-73f2-b88d-c0d215154d8c)中的现有脚本：使用同一源码与 Web，分别生成 portable.zip，再调用 package_windows_universal.ps1 做内容去重和 lzma2 压缩，生成自动选择系统架构的 setup.exe。总流水线额外执行隔离 AppId 的安装、文件哈希与卸载验证；子任务复用 test_packaged_web_runtime.ps1 验证启动、端口复用、冲突回退。

主任务归档 ci-input.zip（应用源文件、经过摘要封存的生成代码、固定的 CI 工具快照、Web 产物和构建记录）与 SHA-256。子任务只接收父构建编号、输入摘要和工具 revision，不再解析分支。各架构/模式的原生目录保留在 C:\sj\n，源码内容不变时保留时间戳，供编译器增量构建；SDK、依赖锁文件或编译器变化会分配独立缓存。总流水线按具体子构建编号取回结果，核对版本、模式、架构、应用/Web SHA、Web 内容摘要、输入包摘要和每个输出文件摘要；不同批次或被修改的包直接拒绝。

等待子任务发生在 node 块之外，不占用主构建 executor。当前 ARM64 主机配置两个 executor，x64 和 ARM64 子任务可同时执行；每个架构任务仍限制同一任务并发，保护原生缓存。单架构选择仍可用，最终安装器也由总流水线重新封装。任一必要子任务失败就不合并、不发成功通知。

最终 EXE 压缩按应用模式选择：Release 使用 `lzma2/ultra64`，Debug 使用 `lzma2/fast`，universal 和单架构行为一致；保留内容去重、SolidCompression 和完整依赖。第 28 次的相同双架构产物重新压缩后从 78,267,755 字节降为 61,519,411 字节，Web ZIP 与安装文件均不改动。压缩耗时由约 6.3 秒增至约 36 秒，以换取约 21.4% 的下载体积缩减。

外部 agent 不需要 GitHub 或飞书凭据，也不需要预装同路径 CI 工具快照；子任务验证父输入 ZIP 后使用包内的脚本。需在节点环境中配置 SI_PWSH、SI_NATIVE_ARCH、SI_NATIVE_FLUTTER；ARM 主机使用 x64 模拟 SDK 时另配 SI_X64_FLUTTER。子任务节点必须安装 C++/Windows SDK、NuGet 与 WebView2；Inno Setup 仅总流水线节点需要。节点注册与传输使用 Jenkins agent 凭据，不能复制管理员登录信息作为下载令牌。

## 本机部署

已提供原生 Windows、用户级 WAR 部署脚本；Controller 默认监听所有接口的 18080 端口，内置 executor 为 0，独立 inbound WebSocket agent 提供两个 executor。Controller 与 agent 在本机使用当前用户身份，复用该用户的 Git Credential Manager。Jenkins 后台保留登录鉴权，agent 和本机管理 API 使用 localhost。生产环境应改为独立用户/主机，并配置团队身份认证、HTTPS 和反向代理。

基础环境：Java 21/25、Node 24/npm 11、Flutter 3.47.8、Visual Studio C++、Windows SDK、NuGet、Inno Setup 6.3+。ARM64 主机可选择原生 SDK 和单独的 x64 SDK，串行生成 universal；x64 主机只启用 x64，ARM64 需另设原生构建节点。所有工作目录必须是本地磁盘。

PowerShell 7 中运行：

```powershell
# 下载固定版本并核对发布方 SHA-256
New-Item -ItemType Directory -Force C:\si-jenkins\downloads | Out-Null
Invoke-WebRequest https://get.jenkins.io/war-stable/2.580.2/jenkins.war -OutFile C:\si-jenkins\downloads\jenkins.war
Invoke-WebRequest https://get.jenkins.io/war-stable/2.580.2/jenkins.war.sha256 -OutFile C:\si-jenkins\downloads\jenkins.war.sha256
node tool/jenkins/download-plugins.cjs C:/si-jenkins
# 独立运行时放在 Jenkins 工具目录，避免依赖 Codex 应用内的临时运行时路径
./tool/jenkins/install-powershell.ps1 -Proxy http://127.0.0.1:7897
# webhook 可通过环境变量传入，避免写进脚本或历史命令文本
./tool/jenkins/install.ps1 -SkipDownloads -RegisterStartup -Executors 2 -LarkWebhook $env:LARK_BUILD_WEBHOOK `
  -X64Flutter C:\si-tools\flutter-3.47.8-x64\flutter -GitProxy http://127.0.0.1:7897
# 等待 Controller 初始化完成后启动 agent
./tool/jenkins/start-agent.ps1
```

登录信息位于 `C:\si-jenkins\private\login.txt`，此目录 ACL 仅允许当前用户和 SYSTEM；bootstrap.json 还包含初始 webhook，不应共享或提交。Jenkins 将 webhook 存入 `lark-build-webhook` 凭据，只有通知阶段绑定到进程。插件列表与校验值保存为 `plugins-lock.json`，WAR 和插件下载均校验 SHA-256（插件可通过镜像下载，以官方元数据校验）。重新部署工具前应备份整个安装目录，尤其是 Jenkins home、凭据密钥和 records。

上面的代理参数适用于本机已存在的代理，与参考构建流程一致；未使用该代理的机器应省略或改为自己的代理。代理只配置本地 agent，不会修改全局 Git 设置，也不应将 127.0.0.1 地址直接用于另一台机器。

首次安装同步 Web 分支目录并创建四个任务：

- `simultaneous-interpreter`：选择参数并打包。
- `simultaneous-interpreter-x64` / `simultaneous-interpreter-arm64`：由总流水线自动调用。
- `refresh-web-build-options`：刷新各分支的 npm scripts 选项；不运行仓库脚本。

安装器在 `C:\si-jenkins\pipeline` 准备工具，再生成按 SHA-256 命名的不可变 `snapshots/<revision>`，每个构建固定使用当时分配的快照。更新工具后重新部署，运行 bootstrap.groovy 更新任务或重启 Controller。不会从任意 Web 分支载入流水线代码。选定应用提交后会覆盖 CI 工具和 Web 构建策略，因此构建来源包含应用 SHA 与独立的 pipelineRevision 两部分。成功构建在归档后清理自己的独立 `C:\sj\b<编号>` 工作区；中断任务会尝试清理本次记录的驱动进程树。

## 环境检查、SDK 登记和迁移

主流水线首先执行 `Validate build environment`，先于源码解析、版本分配、Web 构建和测试。检查 PowerShell、Node/npm、Git、Java、Inno Setup、NuGet、SDK、Visual Studio、C++20/WinRT/Windows SDK 实际编译、各架构 VC 运行库和磁盘（至少 8 GiB）及写权限。主节点检查其标签对应的所选本机架构，子任务在同步原生缓存前再次检查实际执行节点。远端 agent 只检查本机目标 SDK，不需要持有其他架构 SDK 或 Controller 的安装路径。

`config/build-environment.json` 固定 Flutter 3.47.8、Dart 3.13.7、框架/引擎提交及 Node/npm/Java 要求。每个构建节点可配置自己的 `SI_SDK_REGISTRY`，登记该机 SDK 的绝对路径、架构、版本、框架/引擎提交和 Dart EXE SHA-256。SDK 还会经过 PE 架构和真实 `dart --version` 探测。主节点及子任务环境报告、原生探针日志都会归档，构建记录保留 SDK 选择、路径修正和摘要。

已配置路径失效时，只能回退到登记文件中同架构、同版本、同摘要的 SDK；在本次构建进程中修正变量并记录 `repaired=true`，不扫描磁盘、不替换 SDK、不下载未知版本。路径存在但版本/架构/摘要不符时直接失败。未配置登记文件的独立 agent 仍验证显式 SDK 的架构和固定版本，但不会自动修正失效路径；需要自动修正时应显式配置本机登记文件。

迁移本机 SDK 时，先将 SDK 放在固定维护目录，待构建与队列空闲，使用统一入口：

```powershell
./tool/jenkins/configure-environment.ps1 -InstallRoot C:/si-jenkins `
  -NativeFlutter C:/Users/lee/Documents/developments/fvm/versions/stable `
  -X64Flutter C:/fl/flutter
```

该命令先验证 SDK，再同步 installation.json、sdk-registry.json 和 windows-local 节点变量；历史配置及版本摘要保存到 `C:/si-jenkins/environment-history/<UTC时间>`，同步失败会回滚。检查进行中不迁移或删除 SDK。升级版本还须同步修改项目版本策略并重新验证，不能只改环境变量或清理旧目录。首次 install.ps1 也会验证并登记传入 SDK。

可手动运行 Jenkins 的 `validate-build-environment` 任务做独立巡检，不构建、不分配版本、不上传。也可在节点上运行 `tool/jenkins/check-environment.ps1 -CiRoot <已部署工具目录> -OutputDirectory <本地报告目录>`；使用本机 SI_* 配置。已知路径回退仅修正当前进程，巡检报告出现 repaired=true 后应使用统一迁移入口持久同步，避免后续持续依赖回退。

Git 的 fetch/ls-remote/clone 仅对连接重置、DNS、超时、HTTP 408/429/5xx 等可识别的传输瞬断最多尝试三次，间隔 1/2 秒。认证、证书、远端分支不存在、本地引用冲突、SDK/编译和断言错误立即失败，不盲目重跑流水线。Web 构建失败不回退到旧资源。更新中断续传测试仍执行真实 HTTP、强制终止、Range 和完整性校验，启动与下载分别计时，保留退出码及 stdout/stderr 诊断。

2026-11-27 已部署并验证 `validate-build-environment #1` SUCCESS，本机双 SDK、工具版本及双架构原生编译探针均通过。模拟失效 x64 路径可回退到登记 SDK，错误架构会失败并留下报告；非法迁移不修改当前配置。SDK 身份、网络重试分类、历史源码重建、大小写分支映射、Web 缓存/调试同步、生成代码封存回归通过。收紧重试时还修复了 Git 显式 fetch 额外应用 remote.origin.fetch 引起的大小写分支引用冲突。此次为环境检查及回归验证，未重新打包或上传应用。证据见 [环境检查实测记录](jenkins-environment-verification.json)。

## 构建参数

- `WEB_BRANCH`：目录中有兼容脚本的 Web 分支，可搜索。目录是预览，执行时重新解析实际 SHA。
- `BUILD_MODE`：`release` 或 `debug`。
- `WEB_SCRIPT`：联动所选分支。Debug 默认 `build:test`，Release 默认 `build`，可独立改选。
- `TARGET_ARCH`：本机支持的 `arm64`、`x64` 或 `universal`。
- `APP_REF`：应用分支或完整 SHA，默认 main。
- `APP_VERSION`：可选 major.minor.patch，留空读取源码版本。
- `UPLOAD_OSS`：默认不勾选。勾选确认将验证后的安装器覆盖上传到 `download/app/interpreter-pnuts.exe`；成功推送增加固定地址 `https://cdn.pnutsai.com/download/app/interpreter-pnuts.exe`。不区分版本、模式或架构，最后一次成功上传替换之前的文件。
- `SOURCE_BUILD`：原任务历史构建编号，留空构建分支最新版；非空时固定原记录的应用/Web SHA、模式、script，但分配新的 build number，目标架构可另选。

Rebuild 按钮可以复用和修改参数，但仅重填原分支不保证源码不变。需要固定源码时必须填写 `SOURCE_BUILD`。记录保存在每次构建归档及 `C:\si-jenkins\records\<编号>.json`。原记录、对应 commit、外部依赖与工具快照应长期保留；目前重建使用当前已部署工具策略，记录其 revision，不能承诺字节级一致。原始 SHA 不可用或 script 不再被策略支持时明确失败，不回退到分支最新版本。

当前工具将 Web 打包为 `zip-v1`，因此选中的应用源码必须通过 `apps/desktop/web-runtime.json`（schemaVersion=1、packageFormats 包含 zip-v1）声明运行时支持。解析应用 SHA 后、构建 Web 和分配版本前即检查该约定，缺失或不兼容时明确失败。重建只支持目录资源的旧应用时，应使用相匹配的旧 CI 工具，而不能将当前 ZIP 工具覆盖到旧运行时。启动检查的预期/实际资源身份、进程退出状态和标准输出/错误日志归档到子任务 `input/diagnostics/smoke`。

应用 build number 由总流水线调用现有 Windows 版本分配器一次分配，与本机手动打包共用 LOCALAPPDATA/SimultaneousInterpreter/packaging 中的原子计数器，最大 65535。它与 Jenkins BUILD_NUMBER（构建记录编号）是两个不同字段。子流水线不另行分配版本；所有架构使用同一完整版本与 Web 资源。迁移时应备份计数器、records 和 Jenkins 任务编号。

## npm scripts 策略

允许列表在 `config/web-build.json` 的 `npmScripts`。第一版仅接受形如 `vite build --mode <environment>` 的已审核命令，不允许 pre/post script hooks。动态目录和实际执行都经过同一个策略校验。`dev`、`preview`、format、hash 与自定义串联命令不会出现在选项中。新增复杂命令需扩展适配器和验证，不能仅放宽 shell 拼接。

`tool/build_web.ps1 -NpmScript build:gray ...` 会真正执行 `npm run build:gray`，然后检查 dist/index.html，生成包含脚本摘要的 manifest，并复用现有资源摘要校验。原有直接 Vite 构建方式继续可用。script、环境、源码 SHA、锁文件与工具实现均参与缓存标识。

## 下载、通知与保留

OSS 上传复用 pnuts-app APK 的认证协议：Jenkins Username/Password 凭据 `pnuts-oss-upload-account` → `POST /api/auth/login` → Bearer Token → 流式 multipart `POST /api/upload`（`directory=download/app`、`keepOriginalName=true`、文件名固定为 `interpreter-pnuts.exe`）。默认服务为 `http://39.108.75.131:5000`，可通过节点环境变量 `OSS_API_BASE_URL` 指定服务根地址；公开下载域名固定。凭据只在上传阶段绑定，不写入报告、工具快照或应用。

上传阶段每 5 秒输出一次文件传输百分比、已传输/总大小、平均速率及耗时；传输停顿或等待回执时仍持续输出。百分比统计交给 HTTP 请求流的文件字节（不含 multipart 边界），100% 后明确显示“等待服务端确认”，只有成功回执的文件名、大小校验通过才输出“上传成功”。失败保留实际进度并清理进度计时器；日志不输出账号、密码或 Bearer Token。

上传前要求 artifacts 中恰有一个 `*-setup.exe`，并校验对应 `<packageName>.sha256` 中的安装器记录；遵循现有服务 500 MiB 请求限制，文件最多 499 MiB。构建和 Jenkins 归档完成后才上传；核对回执的 success、文件名、大小后才发成功消息。失败使主构建失败，默认不推送，归档安装包及 `oss-upload.json` 可供排查。未勾选时继续原有 Jenkins 下载通知。上传结果记录在 build-record.json 的 ossUpload 中。CDN 缓存刷新遵循现有分发服务策略，上传接口回执不代表所有 CDN 节点已立即更新。

2026-11-23 验证：`node --test tool/test_jenkins_oss.mjs` 的 3 组测试通过（本地 HTTP 服务验证登录、Bearer、multipart、同名覆盖参数及错误回执）；`tool/test_jenkins_oss_notify.ps1` 验证通知条件并模拟 webhook，没有向飞书发送测试消息。既有 records、merge、public URL 回归通过。本机 Jenkins 已部署并回读确认布尔参数默认 false，流水线 Groovy 与 PowerShell 语法检查通过。第 24 次归档的 78,261,918 字节 universal 安装器通过真实文件 SHA-256 上传预检；未重新打包。随后已从 pnuts-app Jenkins 安全迁移 `pnuts-oss-upload-account`，实际上传第 24 次构建的 `2.3.8+24` universal 安装器。验证任务 `simultaneous-interpreter-oss-verification #1` 为 SUCCESS，服务回执 `replaced=true`；固定 CDN 地址返回 HTTP 200，大小 78,261,918 字节，完整 SHA-256 与归档一致（`80a7c8bb35f0b86a16cbc49c10ffefae588888a5eb77f943fcc29a3f920dbf80`）。验证通过后已实际发送一次带固定下载地址的飞书成功推送。凭据仅保存在 Jenkins Credentials 中，仓库不保存账号密码。验证任务完成后禁用，防止重复发布历史安装包。证据见 [OSS 实测记录](jenkins-oss-verification.json)。

成功包通过 `archiveArtifacts` 归档，并附 SHA-256 和 build-record.json。飞书消息包含版本、模式、Web 分支、Web SHA、应用 SHA、npm script、架构、启动方式及具体构建的下载地址。按当前开发验证要求，失败和中断默认不发送飞书消息，错误仅保留在 Jenkins 内部；安装时显式增加 `-NotifyFailures` 才启用失败通知。通知重试不会重新编译。

按当前要求，EXE、portable ZIP 和 SHA-256 通过同一 Jenkins 服务的 `/downloads/<总构建编号>/<文件名>` 免登录下载，并支持 Range 续传。入口只允许当前项目的分发包命名，要求该总构建成功或已通过验证并归档 ready 标记；源码输入 ZIP、内部 JSON、日志和 Jenkins 后台继续登录访问。成功通知绑定 `jenkins-notification-login` 凭据，附上 Jenkins 登录账号及密码；这些值只在通知阶段读取，不写入应用、构建记录或输入 ZIP。

私有 Git 仓库使用持久化裸仓库缓存，构建固定 SHA 并保留历史引用。构建前会补全该提交的文件对象，避免删除临时工作区后损坏 Web 缓存。GitHub 部分克隆缺失的 blob 可以通过官方只读 API 获取，凭据来自当前用户的 Git credential helper，仅保留在内存中；写入缓存前逐一核对 Git 对象 SHA。此方式不替代首次仓库初始化与分支更新所需的 Git 连接。Web 进程会移除 Jenkins 内部调度变量，避免构建编号和流水线快照路径导致依赖缓存每次失效。

推送前会重新检测当前设备有 IPv4 默认网关的活动网卡，优先硬件网卡，再按接口 metric 选择有效 IPv4。每次发送都动态替换构建记录和下载链接主机，保留端口、路径、文件名编码，不会发送 localhost。没有有效局域网地址则明确报错。若 Controller 与通知 agent 分离，必须配置指向 Controller 的外部发布地址，不能使用 agent 的自动 IP。

外网/域名地址通过安装参数 `-PublicBaseUrl 'https://ci.example.com/jenkins/'` 配置，优先于自动局域网 IP，支持反向代理路径前缀。未配置时推送使用 `http://<当前局域网 IPv4>:18080/`。切换 Wi-Fi/网段后无需重建任务；发送时会重新选择 IP。重新部署时应保留外网参数，不能意外清空。可以通过 `-ListenAddress 127.0.0.1` 限制监听到反向代理本机，此时必须正确配置外部可达地址。

其他局域网设备需要能路由到该 IP，并允许入站 TCP 18080。若 Windows 防火墙阻止访问，请在管理员 PowerShell 执行 `tool/jenkins/enable-lan-firewall.ps1`，只放行 LocalSubnet 来源；无需更改当前网络的 Public/Private 分类，也不会自动映射路由器外网端口。分发包匿名下载，后台与内部资料仍需登录。安装包归档默认保留 14 天/最近 10 次，日志 30 天/最近 20 次；两种限制先达到者生效。records 单独保留，正式安装包应另存长期存储并备份。

`.github/workflows/windows.yml` 保留原有 push、pull_request、release 和 workflow_dispatch 触发及打包流程；Jenkins 独立运行。新增参数均保留兼容默认值，原 Actions 继续使用原有构建入口。GitHub 托管任务按其原有规则计算用量，本地 Jenkins 构建不消耗 GitHub Actions runner 额度。

当前两个 executor 下每个架构使用 MSVC /MP1、CMake 并发 1，控制本机 12 GB 内存的同时编译峰值。x64 启动测试使用 38080 段，端口复用测试使用 38120 段；ARM64 对应 39080、39120 段。每次测试建立独立运行配置和数据目录，并探测该范围内的空闲端口，避免并行测试争抢默认 8081。CI 的优雅退出等待上限为 45 秒，默认手动测试仍为 15 秒。`-Executors` 可设为 1..4，`-MsvcParallelism` 可显式指定 1..8；默认单 executor 为 /MP2，多 executor 为 /MP1。安装配置及启动引导会同时更新保存的节点数量和在线 Computer 的 executor 数量。

## 启停与故障排查

```powershell
./tool/jenkins/start.ps1
./tool/jenkins/start-agent.ps1
```

日志位于安装目录的 `controller.err.log`、`agent.err.log`。基础安装的 `-RegisterStartup` 提供用户登录快捷方式；需要后台在 Windows 登录前启动时，以管理员 PowerShell 注册计划任务：

```powershell
& C:\si-jenkins\tools\powershell-7.7.0\pwsh.exe -NoProfile -File C:\si-jenkins\pipeline\tool\jenkins\register-autostart.ps1 -AgentUser 'LEE8062\lee'
```

`Jenkins SI Controller` 在开机 15 秒后以 SYSTEM 身份启动后台，不依赖用户登录；`Jenkins SI Windows Agent` 在指定用户登录 15 秒后连接构建节点，保留用户的 Git 凭据和交互桌面。两个任务的 supervisor 都会监控 Java 退出并自动恢复，任务本身也设置失败重试和无限执行时限。不会保存 Windows 登录密码或设置自动登录。局域网 TCP 端口按 LocalSubnet 范围放行，后台仍需 Jenkins 登录。

本机已于 2026-11-20 注册这两个任务，并验证停止 Controller/agent 后可自动恢复。旧的 `Jenkins SI.lnk` 已备份到安装目录的 private 子目录，避免重复启动；重新运行基础安装不会覆盖已注册任务的启动方式。任务配置与防火墙结果记录在 `autostart-install-result.json`、`autostart-verification.json`。本次使用受控进程重启验证，没有重启 Windows。需要 GUI 安装/启动测试时 agent 应运行在登录的交互桌面会话，不能假定后台任务拥有可见桌面。

首次验收至少运行 Debug 与 Release，确认 npm script 真实执行、Web 环境正确、资源摘要一致、PE 架构和 CRT 审核通过，并验证安装后的 assets 首页、桥接、退出与卸载。无目标架构机器时应记录实际验证范围，不将静态包校验视作另一架构实机验收。

耗时基线、快速压缩对照、生成代码封存和原生缓存说明见 [耗时优化验证](jenkins-performance.md)。
