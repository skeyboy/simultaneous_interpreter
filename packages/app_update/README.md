# interpreter_app_update

Windows 应用更新模块，位于 packages/app_update。当前按 Web 的既有 Android 风格接口工作：接收下载地址和版本号，原样下载，实时回传进度，下载后由应用自动进入安装和重启。

## 当前接口

```js
await window.flutter_inappwebview.callHandler('appUpdate', {
  url: 'https://cdn.pnutsai.com/download/app/interpreter-pnuts.exe',
  key: '2.3.11',
  // sha256: '…'  可选，填入本次安装包 .sha256 文件中的摘要
});
```

缺省 action 表示 download；不要求公钥、signedManifest、安装器证书指纹，也没有额外的更新页面来源白名单。URL 沿用 Web 传入值，不替换扩展名，不把 APK 改名伪装成 Windows 安装器。

下载阶段只写入原始文件并统计字节进度，文件名保留 URL 中的合法名称。下载完毕后，安装阶段才检查是否为 Windows EXE 文件；APK、其他不支持的扩展名或非 Windows 可执行内容会通过原生警告弹窗和 appUpdateStatus.error 提示，不执行安装。网页提供 `sha256` 时，使用 64 位十六进制摘要，大小写均可。下载完成后及安装交接前核对文件大小与 SHA-256，摘要不符返回 `PACKAGE_HASH_MISMATCH`。签名清单与外部摘要必须一致。缺少摘要时仍计算本地 SHA-256，用于后续复核。摘要只能检查内容是否一致，发布者身份验证见下方严格签名模式。

## 环境隔离和版本处理

打包使用 Web 产物的 `viteMode`，不根据 Git 分支或 Flutter Release 推断生产环境。生产版保留原 AppId、目录、快捷方式和默认更新通道 `stable`。例如开发环境的 Release 包会使用独立的 `-development` 注册表项和安装目录、带环境名的快捷方式及 `stable-development` 通道。应用通过 `getFlutterVersion` 返回 `updateEnvironment` 和 `updateChannel`。服务端需要按环境分发对应的安装包，同一个固定 CDN 地址不能自动提供两种环境的安装包。

任务按环境、构建模式、更新通道、签名策略和可执行文件路径隔离。不继承历史共用目录中的下载、最高序号和操作记录。相同网址与版本重发时，优先按预期 SHA-256 区分内容。只有 url/key 的旧请求会重新获取文件大小和强 ETag，缺少可用标识时允许重新下载。运行版本或构建号变化后，不沿用旧完成任务及操作记录。只有安装器完成且实际版本匹配的 URL 任务才记录为 installed。

应用在交接前核对安装包的 Windows 产品名、环境和四段版本。旧安装包没有环境标识，不能从新版应用内发起安装。新安装向导在启动和写入前检查已注册目录和实际选择目录，比较 major.minor.patch.build，允许同版修复，拦截低版本覆盖。确需降级时先卸载该环境的应用，再安装低版本。旧安装向导本身没有这项检查，无法追溯阻止用户直接运行旧包。无环境标识的旧安装目录只允许生产版按原路径升级，旧测试版和生产版共用了目录时建议先卸载旧测试版。

### Windows 回归

`tool/test_windows_update_installer.ps1` 用独立标识编译小型测试安装包，验证版本比较、目录和环境隔离。完整安装验证在 GitHub 托管的临时 x64 机器上执行。手动运行 Windows validation，填写 `verify_update_runs`，依次提供同一分支同一提交上成功构建的生产低版、生产高版、开发版三个运行 ID，以逗号分隔。该模式只下载和验证这些 universal 包，不另行打包或发布。


## 自动更新流程图

```mermaid
flowchart TD
    A[Web 调用 appUpdate，传入 url / key] --> B[原生记录请求，创建异步任务并返回 taskId]
    B --> C[按原 URL 下载到应用缓存]
    C --> D[实时回传 apkDownloadProgress 与 appUpdateStatus]
    D --> E{下载完成?}
    E -->|中断| F[有限重试或 paused，支持恢复]
    F --> C
    E -->|完成| G[安装阶段检查文件格式]
    G -->|不支持| H[原生警告与错误事件，不执行安装]
    G -->|Windows EXE| I{原生业务空闲?}
    I -->|否| J[保留文件，每 2 秒重试]
    J --> I
    I -->|是| K[启动 helper 并创建可见安装器]
    K --> L[确认安装器启动后退出应用<br/>用户按向导完成安装]
    L --> M{安装结果?}
    M -->|成功| N[helper 重启应用，核对实际版本]
    M -->|取消或失败| O[记录原因，停止自动重复安装]
    M -->|需要系统重启| P[记录 awaitingRestart，等待用户重启系统]
```

Web 不需要再次发送 install。readyToInstall 是内部过渡或业务忙碌等待状态。下载后自动打开可见安装向导，确认启动成功后退出当前应用，由用户完成安装；不传 /SILENT、/VERYSILENT 或 /SP-。必要的系统权限提示仍需处理。

## 进度与状态

Flutter → JS 复用 receiveFlutter：

```js
window.addEventListener('receiveFlutter', event => {
  const {key, data} = event.detail;
  if (key === 'apkDownloadProgress') {
    // data.key 是目标版本；progress 是 0～100。
    renderProgress(data.progress);
  }
  if (key === 'appUpdateStatus') {
    // state、taskId、revision、error、字节数等完整状态。
    renderState(data);
  }
});
```

下载进度最多每 250 ms 推送一次，状态变化立即发送。原生 handler 快速受理并返回 Promise，下载和安装在后台执行，避免 15 秒 Bridge 超时。URL-only 请求通过 HTTP HEAD 获取总大小用于进度展示，服务端须支持 HEAD 并返回文件大小。网络错误、HTTP 错误会返回明确错误码，不再伪装成来源或签名配置错误。

宿主也注入 window.interpreterAppUpdate，支持 download({url,key})、getState、subscribe、pause、resume、cancel。新文档先订阅再读取快照，按 taskId/revision 丢弃旧事件。页面刷新不取消原生下载；进程中断后的部分下载恢复 paused，需要重新提供有效 URL，可再次发送相同 url/key 的 download 或显式 resume。

安装器取消、启动失败或不支持的文件格式不会自动循环重试。旧 install 接口保留为主动重试，defer 返回 AUTO_INSTALL_ENABLED。

## Debug 联调

VSCode 配置“译员同传 Windows（局域网更新联调）”使用 DEBUG_STARTUP_URL=http://192.168.0.15:8081/interpreter 直接进入测试页面。普通本地调试配置保持开发前置页。Debug 右键菜单保留刷新、返回、查看日志，不增加更新菜单。

日志窗口搜索 update.bridge 可以看到 appUpdate request / accepted / rejected；搜索 update 可以看到任务状态及错误码。日志记录下载域名和路径，不记录 URL 查询授权信息。

Debug 允许启动更新安装器进行流程测试；安装器安装到其自身目标目录，不会原地替换 VSCode 的构建源码目录。安装后 helper 重新启动应用，实际 version/build 未改变时不会误报已升级成功。

## 可选的严格发布验证

当前默认不要求发布验证配置。后续需要恢复签名验证时显式传入 APP_UPDATE_REQUIRE_SIGNATURE=true，再配置 APP_UPDATE_PUBLIC_KEYS、APP_UPDATE_SIGNERS、APP_UPDATE_HOSTS 和发布服务返回的 signedManifest；[配置示例](config/defines.example.json) 和 [签发工具](tool/sign_release.dart) 保留供使用。业务请求不能自行切换签名策略。

下载仍限定为配置的 HTTPS CDN 域名，默认 cdn.pnutsai.com；任务路径由原生生成，Web 不传本地执行路径、重启路径或安装器命令行。

## 安装与恢复

主 engine 持有唯一任务，各窗口经原生通道访问，只有主业务窗口能控制任务。helper 使用实际进程句柄、就绪事件和同安装目录锁，最多等待退出 60 秒，不强杀。

安装器使用 /APPUPDATE=1 /NORESTART /NORESTARTAPPLICATIONS /RESTARTEXITCODE=3010 及任务日志路径；helper 负责重启，安装器自身不重复启动应用。用户配置与 WebView 数据位于安装目录之外。

任务文件位于 %LOCALAPPDATA%/SimultaneousInterpreter/updates/<appMode>/<updateEnvironment>/<安装路径与通道等信息的摘要>/，包含状态、result.json 和 install.log；短期 URL token 不落盘。已就绪任务重启后重验文件并自动继续，安装器取消的任务保留原因等待主动重试。尚无历史缓存自动清理策略，可显式 cancel 当前任务。

目前仍采用保守业务忙碌门禁：关闭其他业务副窗口，并在结束麦克风业务后刷新/关闭持有授权的文档。其他实例仍占用安装目录时拒绝安装。Release 安装版支持同布局全量更新，差分更新、其他平台和跨布局迁移未实现。

## 验证

模块目录执行 dart test，根目录执行 node tool/test_app_update_client.cjs；统一检查为 dart run tool/check.dart。原生辅助进程可独立使用 packages/app_update/windows 下的 CMakeLists.txt 构建。

测试覆盖 URL/key 无签名配置下载、下载原样保留 APK、仅安装阶段警告、自动安装、进度、恢复、忙碌重试和失败处理。真实 CDN 安装执行需由测试用户在 Debug 页面触发；不会在单元测试中安装远程软件。
## Debug 安装交接失败修复（2026-11-17）

下载 100% 后出现 INSTALLER_LAUNCH_FAILED 的已复现原因：Debug CRT 的 wcscpy_s 会将字符串结束符之后的缓冲区填为 0xFE，旧 helper 检查数组最后一格是否为零，将正常路径误判为非法参数并退出。现在按缓冲区边界查找结束符，并循环读取完整交接数据。

交接改为原生立即创建进程、Dart 异步轮询安装器启动信号（最长 60 秒），不再在 Windows 主线程阻塞等 3 秒。只有就绪后才上报 installerLaunched；错误保留启动阶段、Win32 错误或 helper 退出码。再次更新同版本时，helper 启动失败可复用已下载文件，不重复下载。

默认签名验证继续关闭。helper 通过可见向导运行 Inno 安装器，完成后重新启动应用；需要提升权限时走操作系统正常的授权流程。

原生 CTest 增加普通握手、分段管道读取及未签名测试安装器自动执行/重启验证。旧 Debug helper 在有效参数测试中退出码为 2，修复后完整生命周期通过；测试安装器只写标记文件，不会修改真实应用安装目录。
## 任务冲突与可见安装向导修复（2026-11-18）

TASK_CONFLICT 的原因是旧暂停/就绪任务持久化占槽，URL 模式又为每次请求递增生成 releaseId；旧 Web 只有 {url,key}，没有先 cancel 的 UI。现在同一 URL（忽略授权 query）和版本复用任务：暂停任务自动恢复、已有包重新打开向导；不同目标自动停止旧下载/等待计时器并替换。已交接给真实安装器的任务仍去重，不启动第二个安装器。

另已发现 result.json 为 completed、install.log 明确成功，但 state.json 仍是 installerLaunched 的旧任务。安装器返回成功与“实际运行版本匹配”分开记录：原生/Web 版本不一致时记录 installationCompleted，不误报 installed，也不继续占着活动任务槽。

当前流程：下载完成 → 安装阶段检查格式 → helper 创建可见 EXE 安装器 → 成功后通知 Flutter 退出全部窗口 → 用户点击安装向导完成安装 → helper 记录结果并重启应用。不传静默参数，不等待 Web JS 确认。创建安装器失败或用户拒绝系统提权时保留当前应用，并通过任务错误提供原因；不会先退出后让用户面对没有反应的桌面。

原生回归使用无副作用的测试安装器，断言它在父进程退出前已经启动，且启动参数中没有静默选项；不自动安装远程 CDN 软件。
本次验证：32 项模块测试、4 项桥接测试、5 项原生测试和静态分析通过；ARM64 Debug 构建通过。原生测试覆盖安装器在应用退出前启动、没有静默参数，以及创建安装器失败时应用仍运行。真实远程 EXE 的向导点击与覆盖安装仍需人工验证。

## 安装完成自动清理（2026-11-18）

安装器退出码为成功或需要系统重启时，helper 关闭文件句柄后删除本次下载包及 .part；取消/失败时保留文件供主动重试。应用下次启动会处理有成功结果的任务目录，删除遗留 .exe / .part（包括已退出的 update_helper.exe），保留 result.json 和 install.log。范围限于更新缓存中的任务目录，不跟随符号链接、不递归删除未知目录。

当前任务完成后记录 packageCleanedAt 和 cleanupPending；遇到文件占用时每 5 秒重试，最多 3 次，仍失败则下次启动继续。保留完成状态及 URL/版本身份，同一目标的重复 Web 请求只返回已有结果，不重新下载或安装；不同目标仍可正常更新。当前版本或安装器成功结果已经确认的包才会清理，不通过“文件名相同”判定已安装。

新增测试验证成功后清包、保留日志、重复请求去重及取消后保留文件；原生生命周期测试还断言安装器成功退出后 setup.exe 已不存在。

Debug assets 页顶部提供手动更新面板：内置测试页不会自动下载，只有点击“下载并打开安装向导”才发送 url/key。联调构建可用 DEBUG_LOG_FILE 记录本地 JSONL 日志，应用退出后仍可分析交接和退出记录。
### 人工联调结果（2026-11-18）

本次使用内置 assets 的更新测试面板，由用户手动触发目标 2.3.7 的更新。任务 0b4d8f2589d472abbd97620bcf1a5a29 的日志依次记录 downloading → readyToInstall → preparingInstall → Update helper ready → installerLaunched → Window preparing to exit。安装器日志出现 Installation process succeeded，result.json 为 completed / OK。

重启后的任务为 installationCompleted（Web 版本与当前 Debug 原生版本区分），cleanupPending=false，且有 packageCleanedAt。任务目录仅剩 install.log 与 result.json，下载 EXE、分片和 helper 均已删除。用户再次点击同一 URL / 2.3.7，返回同一个完成任务，没有再次下载或启动安装器。旧成功任务目录也只保留日志及结果。

本地验证报告：C:/si-app-update-1117/build/asset-update-cleanup-verified-1118.json；持续日志：C:/si-app-update-1117/build/asset-update-test-1118.jsonl。自动测试：34 项模块测试、5 项桥接测试、5 项原生测试及手动测试页协议检查通过，静态分析和 ARM64 Debug 构建通过。

## 强制重启后的下载恢复修复（2026-11-18）

暂停/失败的当前任务再次收到 download 或 resume 时，即使 operationId 与原请求相同，也会重新启动下载，不再只返回历史结果；相同请求仍复用 taskId。严格签名模式下，同一发布的暂停/失败任务也可通过重新提供合法发布信息恢复。仍在运行或已经完成的请求保持去重。

启动和恢复时以磁盘 .part 文件长度重新计算字节数与百分比，清空旧速率与 ETA；桥接受理请求后立即推送任务快照。有可靠 ETag 且服务端支持 Range 时续传，服务端返回 200 时覆盖重下。短期 URL 不落盘，重启后由网页重新提供有效 URL。

回归包含真实子进程下载后强制终止，再以原 operationId 恢复，验证 Range: bytes=10-、文件内容一致及模拟安装交接。40 项模块测试、6 项桥接测试及相关静态分析通过。详细根因、下载位置与复测步骤见[下载恢复排查记录](../../docs/update-resume-investigation.md)。
