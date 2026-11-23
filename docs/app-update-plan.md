# Web 检测、应用端自动安装与重启方案

资源版本与安装链路的完整流程图、时序图及故障恢复表见 [更新到安装执行全流程](asset-update-diagnosis.md#从资源更新到安装执行的完整流程)，覆盖构建发布、下载交接、可见向导、结果重启及安装后资源校验。

> 2026-11-18 流程修订：下载后自动打开可见安装向导，启动成功再退出当前应用，由用户点击向导完成安装。helper 不再传静默参数。URL-only 请求自动恢复/替换尚未交接的旧任务，避免 TASK_CONFLICT；实际实现及恢复规则见模块 README。

> 2026-11-18 下载恢复修订：强制终止后的任务恢复为 paused，Web 重新提供有效 URL 后可用原 download 或显式 resume 续传；复用 operationId 不再阻止暂停任务恢复。启动/恢复按实际分片重算进度，桥接受理后立即推送当前快照。[根因与强杀回归记录](update-resume-investigation.md)。


> 当前实现调整（2026-11-17）：默认仅接收 Web 的 {url,key}，不要求发布签名/证书配置，不做额外更新来源白名单。下载原始文件并回传进度，安装阶段才判断格式并对不支持文件告警。下文签名清单章节为可选严格模式设计，当前行为以 [模块文档](../packages/app_update/README.md) 为准。


更新日期：2026-11-18。当前实现位于 [packages/app_update](../packages/app_update/README.md)。本版取代此前“下载完成后等待 Web 发出 install”的流程；Web 发起更新下载后，应用负责完整升级，不需要 JS 二次确认。Debug 右键菜单不新增更新入口。

## 1. 流程与职责

1. Web 通过 getFlutterVersion 获取宿主版本、架构、渠道和能力，向发布服务检查是否有新版本。
2. Web 将下载 URL、目标版本 key 通过 appUpdate 交给 Flutter；严格签名模式另提供 signedManifest。Promise 快速返回 taskId，不等待下载或安装。
3. Flutter 持久化任务、流式下载文件，向 Web 上报 0～100 的下载进度。
4. 下载完成后校验文件大小并记录/核对 SHA-256，安装阶段检查 EXE 格式。严格签名模式还验证发布清单与安装器 Authenticode 发布者。
5. 校验通过自动进入 preparingInstall，不显示“立即安装/稍后安装”的 Web 确认步骤。
6. 原生业务忙碌时返回 APP_BUSY 状态，保留文件，每 2 秒自动重试；业务空闲后继续安装，无需 Web 指令。
7. Flutter 与独立 update_helper.exe 握手，helper 校验包并创建可见安装器；确认安装器启动后，Flutter 退出全部窗口和引擎。创建安装器失败时保留当前应用并上报原因。
8. 用户完成安装后 helper 重启应用；新应用根据实际版本和 build 确认 installed。安装器成功但 Web 版本与实际原生版本不匹配时记录 installationCompleted，释放任务占槽并清理成功包。

Web 负责检测、发起下载和状态展示；Flutter 负责下载、校验、安装时机与恢复；Windows helper 负责跨进程安装和重启。安装器保留现有可见向导及系统权限流程，“无需 JS 确认”不表示绕过系统授权或安装器取消。

```mermaid
sequenceDiagram
    participant W as Web
    participant F as Flutter 更新服务
    participant S as 发布服务/CDN
    participant H as Windows helper
    W->>F: getFlutterVersion()
    F-->>W: version 事件与能力
    W->>S: 检测新版本
    S-->>W: URL、目标版本（严格模式另含签名清单）
    W->>F: appUpdate({url,key})
    F-->>W: taskId
    F->>S: 流式下载
    loop 下载中
        F-->>W: apkDownloadProgress / appUpdateStatus
    end
    F->>F: 校验文件（严格模式另验签）
    Note over F: 自动进入安装，不等待 Web install
    loop 原生业务忙碌
        F-->>W: APP_BUSY，等待空闲
        F->>F: 每 2 秒重试安装门禁
    end
    F->>H: 受限句柄交接与就绪握手
    H->>H: 校验包、创建可见安装器
    H-->>F: 安装器已启动
    F->>F: 退出所有窗口和引擎
    H->>H: 跟踪安装器结果
    H->>F: 安装完成后启动新应用
    F->>F: 核对实际 version/build
```

## 2. 范围及工程基础

当前工程以 Windows 为主，首阶段支持 Inno Setup 安装版同布局全量升级，包括 x64、ARM64、universal。沿用既有 AppId、用户安装目录和快捷方式；Debug/Release 身份隔离。便携版不能直接安装覆盖；跨布局迁移、差分更新、macOS/iOS/Android 原生安装适配不在本阶段范围内。

- [桥接框架](bridge.md) 使用命名 raw handler、插件 Promise 与 receiveFlutter，不新增 RPC 传输层。
- 导航会使旧 WebBridgeSession 失效，下载任务由主 engine 持有，不依附页面。
- 关闭主窗口会隐藏到托盘；更新使用真正的全应用退出，等待引擎清理完成。
- handler 的 15 秒超时只用于受理操作，大包下载与安装均为异步任务。
- 同一安装实例只有一个协调器和任务锁，各窗口通过原生通道访问；主业务窗口可控制任务，副窗口只读。

## 3. 复用 Web Android 通信

复核 Web 检出 d50c9875aa3019584e2afaba101c9f31d34db03a：

| 源码 | 已有约定 | 当前采用方式 |
| --- | --- | --- |
| useAndroid.ts | getFlutterVersion()，监听 version 的 version/build/channel | 保留，并扩展平台及能力 |
| updateApp() | appUpdate({url,key})；key 为 latestVersion | key 始终为目标版本，缺省 action 为 download |
| apkDownloadProgress | data.progress 按百分比消费，data.key 为版本 | 两种事件均采用 0～100，补 taskId/revision |
| updateNotification | 通过 getVersionInfo 检测、展示公告和进度 | Windows 接入原生版本与自动安装提示，取消安装确认按钮 |
| getVersionInfo | GET /api/versionManagement/latestVersion，platform/brandCode | 优先扩展现有接口返回 Windows 包及可信发布元数据 |

原 Web 的 isMobileApp/isWebviewApp 排除 Windows Flutter；getDetailedPlatform 返回 pc，getPlatformParam 映射 web。业务 Web 需要专用 Windows 能力分支，不能直接复用 APK 地址或普通 Web 的 app_version_confirmed 基线。不要全局改动平台 helper 影响支付及音频。

wrapCallHandler 会字符串化对象且丢失 Promise；当前未启用，Windows 更新通路也不启用。宿主注入 window.interpreterAppUpdate，可在 Bridge ready 后使用。

## 4. 发布接口与信任信息

服务端根据 appId、platform、osArch/processArch、version/buildNumber、安装布局、模式、updateChannel、OS build 筛选版本。ARM64 OS 上的 x64 进程不能仅根据 OS 推断包类型。

version.channel 保留 pnuts/google 分发语义；新增 updateChannel 表示 stable/gray 发布轨道。发布流水线使用全局递增的 releaseSequence，当前实现以原生 buildNumber 为初始基线，构建号与发布序号应使用同一递增序列，不按版本字符串判断新旧。

无更新返回 hasUpdate=false；有更新的规范化响应：

```json
{
  "hasUpdate": true,
  "version": "2.3.9",
  "releaseNotes": "修复稳定性问题",
  "download": {"url": "https://downloads.example.com/releases/109/setup.exe"},
  "signedManifest": {
    "keyId": "release-key-2026",
    "payloadBase64": "<原始清单 UTF-8 字节的 base64>",
    "signatureBase64": "<Ed25519 签名 base64>"
  }
}
```

清单 payload 包含 schemaVersion=1、releaseId、appId、channel、appMode、platform、arch、packageLayout、packageType=inno-exe、version、buildNumber、releaseSequence、minOsBuildX64、minOsBuildArm64、minBridgeProtocolVersion、sizeBytes、sha256、expiresAt（UTC）。具体字段示例及签发工具见模块说明。Flutter 固定公钥验证原始字节后解析 JSON，拒绝重复 key、过期、目标不兼容及降级。

先对最终安装器做 Authenticode 签名，再计算哈希并签发清单。同 releaseId 内容不可覆盖。CDN 签名 URL 可独立刷新，最终文件身份由签名清单中的哈希约束，短期 URL 凭据不持久化。

原有版本接口的 result.versionNumber/description/isForceUpdate 可映射为展示字段，另补 download/signedManifest。强制更新是业务最低版本策略，不表示可绕过原生忙碌检查或强杀会话。

## 5. Bridge 操作与事件

getFlutterVersion() 无参，返回 JSON 并发送 version 事件。保留 version/build/channel，增加 buildNumber、平台、架构、模式、布局、updateChannel、releaseSequence、协议版本及 capabilities。

capabilities 新增 autoInstallAfterDownload=true；canDownload/canResume 表示配置可用，canInstall 表示宿主支持当前安装模式。supportsInstallCommand 保留为旧版本手动重试兼容能力，不代表正常流程必须发送 install。

| appUpdate.action | 参数 | 行为 |
| --- | --- | --- |
| download（可省略） | url,key，可选 operationId；严格模式另含 signedManifest | 创建/复用任务；暂停/失败任务可恢复，完成下载校验后自动安装 |
| getState | 可选 taskId | 当前任务快照 |
| subscribe / unsubscribe | 无 | 绑定/解除当前文档状态通知 |
| pause | taskId | 仅暂停下载阶段，保留部分文件 |
| resume | taskId，可选新 url | 恢复下载，完成后继续自动安装 |
| cancel | taskId | 安装交接前取消任务并清理文件；交接后拒绝 |
| install（兼容重试） | taskId,key,operationId | 仅为已取消/忙碌就绪任务的显式重试入口，正常流程不使用 |
| defer（废弃） | taskId | 返回 AUTO_INSTALL_ENABLED，不能禁用自动安装 |

operationId 用于业务幂等；活动任务的重复相同操作返回当前快照，内容不同拒绝。若当前任务 paused/failed，原 download/resume 操作的重放会重新启动恢复，继续复用 taskId。同 releaseId+sha256 复用签名任务；URL 模式按 URL 来源/路径与版本识别同一目标，忽略授权 query。仅严格模式在缺少可信清单时返回 RELEASE_METADATA_REQUIRED，默认接收合法下载域名的 {url,key}。

```js
await interpreter.ready();
const updates = window.interpreterAppUpdate;
const unsubscribe = await updates.subscribe(task => renderUpdateState(task));
const release = await updates.check('https://your-api.example.com/app-updates/check');
// Web 提示本次更新会自动退出并重启；用户发起更新后只提交一次下载。
if (release.hasUpdate) await updates.download(release, crypto.randomUUID());
// 下载后无需 install/defer，状态由应用自动推进。
```

Flutter 通过 receiveFlutter 发送 appUpdateStatus 完整快照，以及兼容的 apkDownloadProgress。外层 key 是事件名，data.key 是目标版本。进度 0～100、taskId、revision、state、downloadedBytes、totalBytes、速度、剩余时间、error、updatedAt 均来自同一任务。

Web 先监听后 subscribe，使用返回快照补齐刷新期间状态，并忽略同任务较旧 revision。桥接受理后立即推送当前快照及适用状态下的兼容进度，即使重复请求没有产生新状态也能恢复页面显示。进度最多每 250 ms 推送，状态变化立即发送。100% 仅表示传输结束，界面接着展示校验中、准备安装、正在退出并安装，不能根据百分比自行运行命令。应用退出后旧 WebView 不再收安装结果，下一次启动查询持久化状态。

## 6. 状态与自动安装恢复

```mermaid
stateDiagram-v2
    [*] --> queued
    queued --> downloading
    downloading --> paused: 暂停或进程中断
    paused --> queued: download 或 resume，提供有效 URL
    failed --> queued: download 或 resume，提供有效 URL
    downloading --> verifying
    verifying --> readyToInstall: 校验通过
    readyToInstall --> preparingInstall: 原生自动推进
    preparingInstall --> readyToInstall: APP_BUSY
    readyToInstall --> preparingInstall: 原生定时重试
    preparingInstall --> installerLaunched: helper 接受交接
    installerLaunched --> awaitingRestart: 需要系统重启
    installerLaunched --> installed: 新版本启动并核对
    installerLaunched --> readyToInstall: 安装器取消，停止自动重试
    preparingInstall --> failed: 非忙碌错误
    verifying --> failed: 校验失败
```

- readyToInstall 是内部过渡或门禁等待状态，不表示等待 Web 确认。业务忙碌时每 2 秒重试，无需页面在线。
- 页面刷新/关闭不取消更新任务；应用正常关闭会停止定时器和下载 worker。进程中断后的部分下载恢复 paused，按磁盘 .part 重算字节数、百分比并清空旧速率/ETA。Web 重新提供有效 URL，可再次发送同一版本的 download 或显式 resume；支持复用原 operationId。
- 无错误的就绪包或 APP_BUSY 就绪包重启后重新验证并自动安装，防止崩溃后丢失更新进程。
- 安装器取消或安装失败时不自动循环重试，避免取消后不断重启/弹窗；记录原因，保留包供后续主动重试。
- install 兼容重试与自动 worker 串行，取消或关闭会清理定时器，不能重复交接。
- installed 只以实际 version/build 匹配确认；曾启动安装器不等于升级成功。

## 7. 下载与安全边界

流式 HttpClient 写入 .part，强 ETag 配合 Range/If-Range；206 检查起点/完整大小/对象身份，200 截断重写，416 在必要时重下。最终大小、哈希和发布者验证通过后重命名为 setup.exe。

允许域名仅 HTTPS，逐跳检查重定向，拒绝 file/data/UNC 和非配置来源。连接/无数据超时、有限退避与抖动、Retry-After、暂停/取消均由模块处理；401/403 通知 Web 刷新地址。下载前按包大小的 4 倍加 64 MiB 估算空间，磁盘异常终止任务。

更新 handler 校验实际 WebView2 消息来源及当前文档，宿主只允许内置业务页或配置的远程 HTTPS origin，开发目录/demo 无权限。所有安装路径、helper 参数和重启目标由原生派生，Web 不得指定本地执行路径或任意命令行。

Ed25519 信任公钥和 Authenticode 证书 SHA-256 指纹通过构建配置注入，未配置时能力关闭。安装前和 helper 内重新验证文件，helper 持有禁止写/删共享的文件句柄直至安装结束。Authenticode 使用系统信任和缓存链数据，当前不做联网吊销查询。

## 8. Windows 安装与重启

沿用 Inno Setup 当前用户安装及稳定 AppId。helper 使用静态运行库、复制至任务目录，受限继承句柄列表交接，持有真实父进程句柄与跨进程锁。应用退出后再次检查其他同目录实例；等待超时不强杀，不覆盖仍占用的文件。

安装器使用可见向导，固定 /APPUPDATE=1 /NORESTART /NORESTARTAPPLICATIONS /RESTARTEXITCODE=3010 和内部日志路径。APPUPDATE 关闭安装器自身的启动选项，统一由 helper 启动新程序，避免重复启动。0 为成功，2/5 为取消，3010 为本方案约定的需要重启码，其他错误持久化为失败。系统重启仍由用户控制。

当前宿主对业务副窗口和已获准使用麦克风的当前文档采用保守忙碌门禁：结束业务并关闭副窗口、导航/刷新释放文档后才可安装；JS 无法用 busy=false 绕过。接入原生音频任务服务后可用更精确的会话状态替代。

任务、result.json 和 install.log 位于用户本地应用数据目录；安装更新不覆盖用户配置或 WebView 数据。自动清理历史任务和保留期限尚未实现。

## 9. 验收与发布

核心验收：仅一次 download 即可触发校验、安装、应用退出与重启；不需要任何 Web install、确认回调或在线页面。覆盖忙碌后自动继续、重启恢复、取消后的停止重试、暂停/取消清理计时器、重复操作无重复 helper、包被修改时拒绝执行，以及原生版本确认。

实施配置、工具和实际验证结果见模块 README。正式发布仍需后端提供 Windows 签名清单与包、生产公钥/证书指纹、业务 Web 分流及自动安装提示；真实签名包覆盖升级、x64/Release 和跨版本用户数据需在发布环境验收。
