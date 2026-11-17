# Web 驱动的应用更新方案

调研日期：2026-11-17。文档状态：设计方案与实施进展。下文描述目标流程，实际交付范围以模块说明为准。桥接设计已按本地 Web 源码中的 Android 更新通路复核，采用保留现有入口、增量扩展的方式。

实施进展（2026-11-17）：已在 `packages/app_update` 创建更新业务模块，并接入 Windows 宿主、原生安装辅助进程和 Web 客户端。以下保留目标设计，实际能力、构建配置及尚未接入的后端/Web 弹窗见 [模块说明](../packages/app_update/README.md)。未新增 Debug 右键菜单入口。

## 1. 方案结论与范围

采用“Web 检测更新与决定安装时机，Flutter 执行下载和校验，平台安装适配器完成升级”的方案，满足以下流程：

1. Web 获取 Flutter 的真实版本、平台、架构与更新能力，向业务服务端检测更新。
2. Web 通过 JS Bridge 将下载地址及可信发布元数据交给 Flutter；Flutter 创建持久化下载任务，立即返回任务标识。
3. Flutter 下载文件并持续向 Web 上报进度；下载完成后执行大小、哈希、发布签名及平台适配校验。
4. 校验通过进入 `readyToInstall`，Web 显示“立即安装 / 稍后安装”。仅收到明确的安装指令后才开始安装交接。
5. Windows 独立更新进程等待所有应用窗口及主进程退出，运行安装器并记录结果；新版本启动后核对版本，确认升级是否成功。

本项目第一阶段聚焦 **Windows 安装版全量更新**：复用现有 Inno Setup `setup.exe`，支持 x64、ARM64 和 universal 安装包。不单独替换运行中的 Flutter exe/DLL，不在第一阶段实现差分包或便携版原地覆盖。便携版先提供打开官方发布页、手动升级的能力。

Web 的“是否安装”控制的是发起安装请求的时机。系统权限、安装器确认、文件占用等仍由 Flutter 和操作系统判断；不能承诺所有平台都可静默安装。

## 2. 当前工程基础

| 当前能力 | 代码或文档 | 对方案的影响 |
| --- | --- | --- |
| Windows Flutter 工程，macOS 尚无 runner | [README](../README.md) | Windows 是首个落地平台 |
| JS 原生参数调用、Promise 返回 | [JS 接入说明](web-page-js-integration.md)、`BridgeRegistry.registerRawCallback` | 可以沿用 `appUpdate` 名称，避免新增传输层 |
| Flutter → Web 的 `receiveFlutter` 事件 | [Bridge 文档](bridge.md)、`WebBridgeSession.sendToJs` | 下载进度、状态通过同一事件通道发送 |
| 导航、刷新后旧 session 失效 | `modules/webview/lib/src/web_bridge_session.dart` | 任务不能依附某个 WebView，页面重建后主动恢复状态 |
| Web Android 使用 `appUpdate({url, key})`、`getFlutterVersion` 与 `apkDownloadProgress` | 本节源码复核记录 | `key` 是目标版本，进度为百分比；保留这些约定并补充安装控制 |
| Inno Setup，`PrivilegesRequired=lowest` | `tool/windows/installer.iss` | 沿用当前用户安装模型，通常不需要管理员权限 |
| 安装器支持 x64 / ARM64 / universal | [Windows 打包说明](../README.md) | 必须校验包架构、安装布局和运行模式 |
| 关闭主窗口仅隐藏到托盘 | [窗口方案](windows.md) | 更新必须执行真正的全应用退出，不能模拟点击关闭 |

现有 Bridge 的业务调用有 15 秒超时。下载和安装都必须采用“快速受理 + 异步任务”，不能让 `callHandler` 一直等待整个下载完成。

`DesktopAppInfo` 当前只提供应用名及平台，版本号、build、架构、安装模式等仍需新增可靠的原生信息读取。不能以 Web 的版本号或写死的 Dart 常量替代已安装应用版本。

当前安装器中 Release 与 Debug 使用不同 `AppId`；单架构与 universal 的文件布局不同。自动更新应优先匹配已安装包的布局；跨布局迁移须另行验证旧文件清理和快捷方式更新。开发目录不能被误判为安装版。

### 2.1 Web Android 更新源码复核

本次读取本地 `web/conference-translation-control`，HEAD 为 `d50c9875aa3019584e2afaba101c9f31d34db03a`。以下是该检出源码的行为，未读取 Android 原生实现，不能据此断言 Android 下载后是否自动安装。

| 入口 | 实际行为 | 设计依据 |
| --- | --- | --- |
| [`useAndroid.ts`](../web/conference-translation-control/src/hooks/useAndroid.ts) 的 `useFlutterListener` | 挂载时先监听 `receiveFlutter`，再无参调用 `getFlutterVersion`；`version` 事件读取 `{version,build,channel}` | 保留版本 handler 和事件，增加能力字段 |
| 同文件 `updateApp` | `key = latestVersion.value`，拼接 `https://cdn.pnutsai.com/download/app/${brand}.apk`，调用 `appUpdate({url,key})` 并返回底层结果 | `key` 是版本标识，不是操作类型；Windows 地址必须另选 |
| 同文件下载监听 | `apkDownloadProgress` 读取 `data.progress`，向下取整，且小于 1 时写成 1；`data.key` 仅打印日志 | 现有消费约定为 0～100 百分比；需要增加任务过滤及合法值检查 |
| [`updateNotification/index.vue`](../web/conference-translation-control/src/components/updateNotification/index.vue) | 通过 `getVersionInfo()` 检测，展示版本说明、强制提示、忽略版本和后台更新；以 `0/100` 区分下载前后 | 可复用 UI，但不能仅靠百分比判断可安装 |
| 同一组件 | 没有独立的“立即安装”Bridge 调用；准备状态 10 秒后只提示等待，权限拒绝时重置准备状态 | 新增安装分支和异步失败状态，避免无限等待 |
| [`deviceData.ts`](../web/conference-translation-control/src/store/deviceData.ts) | 保存 `flutterVersion/flutterBuild/downloadProgress/latestVersion/isForceUpdate`，`downloadChannel` 类型为 `pnuts / google / null` | 复用展示字段；发布渠道 stable/gray 不能直接写入旧 downloadChannel |
| [`meet.ts`](../web/conference-translation-control/src/api/meet.ts) 的 `getVersionInfo` | `GET /api/versionManagement/latestVersion`，参数为 `platform,brandCode`，读取 `result.versionNumber/description/isForceUpdate` | 优先扩展现有服务，不要求另建检测 API |

需要专门处理的 Windows 差异：`isWebviewApp()` 和 `isMobileApp()` 明确排除 Windows Flutter；`getDetailedPlatform()` 将其返回为 `pc`，`getPlatformParam()` 再映射成 `web`。所以当前 Windows Flutter 会进入普通 Web 更新分支，无法直接复用 Android 的原生更新按钮。组件中 `deviceType === 'win'` 的提前返回也需要保留给原有桌面通路，不宜直接全局删除。

此外，`wrapCallHandler()` 会将对象转为字符串且不返回 Promise，但 `App.vue` 当前注释了其调用。Windows 更新不能启用该全局包装；新封装须保留对象参数和 Promise，并在 ready 后从 `window` 获取 Bridge，避免沿用模块加载时捕获的空引用。

## 3. 职责与整体流程

| 角色 | 职责 |
| --- | --- |
| Web | 检测更新、展示更新说明、提示下载、展示进度、发出安装或暂缓指令、刷新后恢复界面 |
| 业务服务端 / 发布服务 | 版本筛选、灰度、发布签名、渠道隔离、不可变包发布、下载授权刷新 |
| Flutter 更新服务 | 能力查询、请求校验、持久化任务、下载/恢复/取消、包验证、进度事件、安装前业务检查 |
| Windows 更新辅助进程 | 独立持有安装交接，等待应用退出，调用安装器、记录结果、按约定重启应用 |
| Inno Setup 安装器 | 文件升级、安装目录与快捷方式维护、系统依赖检查 |

```mermaid
sequenceDiagram
    participant W as Web
    participant F as Flutter 更新服务
    participant S as 发布服务 / CDN
    participant H as Windows 更新辅助进程
    W->>F: getFlutterVersion()
    F-->>W: version 事件 + Promise 返回版本、架构、能力
    W->>S: 检测版本
    S-->>W: 发布信息、下载地址、签名
    W->>F: appUpdate(action=download, key=目标版本, url, signedManifest)
    F-->>W: taskId + queued 状态
    F->>S: 流式下载
    loop 下载期间
        F-->>W: apkDownloadProgress(key, progress=0..100)
        F-->>W: appUpdateStatus(任务状态快照)
    end
    F->>F: 校验大小、哈希、签名、目标平台
    F-->>W: readyToInstall
    Note over W,F: 等待 Web 明确决定，下载完成不会触发安装
    W->>F: appUpdate(action=install, taskId)
    F->>F: 检查任务与业务状态、持久化交接
    F->>H: 启动辅助进程并完成就绪握手
    F-->>W: 接受安装请求 / 交接状态（尽力通知）
    F->>F: 停止业务、关闭所有窗口并退出
    H->>H: 等待目标进程退出，再运行 setup.exe
    H->>H: 记录安装结果，必要时启动新版本
    Note over W,H: 安装期间旧 WebView 已退出，结果在下次启动查询
```

多窗口下，一个应用安装实例只能有一个更新任务和安装锁。各 Flutter engine 通过原生通道访问主实例的更新协调器，不能分别创建各自的“单例”下载器。仅主业务窗口可控制下载及安装，其他获准窗口最多只读订阅状态。

## 4. 发布服务与版本元数据

### 4.1 更新检测

优先扩展现有 `GET /api/versionManagement/latestVersion`，保留 `platform/brandCode` 与 `result.versionNumber/description/isForceUpdate`，新增平台包地址及签名元数据。Windows Flutter 由专用适配层提交服务端约定的 Windows 原生平台值，不再按 `web` 查询；平台枚举须与后端统一，不擅自沿用 Android 的值。

若现有接口不适合承载包筛选，可另设 `POST /api/app-updates/check`。下列为扩展查询参数的语义示例，来自 `getFlutterVersion` 的返回数据，不表示新 API 已存在：

```json
{
  "appId": "simultaneous_interpreter",
  "platform": "windows",
  "osArch": "arm64",
  "processArch": "arm64",
  "version": "2.3.8",
  "buildNumber": 108,
  "releaseSequence": 108,
  "channel": "stable",
  "appMode": "release",
  "installationMode": "installed",
  "packageLayout": "universal",
  "bridgeProtocolVersion": 1
}
```

建议发布流水线生成单调递增的 `releaseSequence`，作为同应用、同渠道的升级顺序；当前发布尚无此字段时，首次接入以已安装版本与 build 的既定规则建立基线。`version` 用于展示及语义版本校验，`buildNumber` 用于产物核对，不做字符串大小比较，例如 `2.10.0` 与 `2.9.0`。

请求中的 `channel:stable` 来自新增 `updateChannel`，表示发布轨道；原 Web 版本事件里的 `channel:pnuts/google` 表示分发渠道，两者不可混用。沿用旧接口时，由 Web 适配器把 `result.versionNumber` 映射为展示版本、`description` 映射为更新说明、`isForceUpdate` 映射为提示策略；包信息仍需按本节补齐，不能只依据版本公告生成下载执行权限。

服务端按 OS 版本、系统/进程架构、安装布局、渠道、最低 Bridge 协议及灰度条件筛选。ARM64 Windows 上运行 x64 进程时不能仅凭进程架构推断系统架构，也不能自动切换安装布局。

无更新返回 `{"hasUpdate":false}`。有更新时返回以下结构，所有数值和地址仅为示意：

```json
{
  "hasUpdate": true,
  "releaseNotes": "修复连接稳定性问题",
  "mandatory": false,
  "download": {
    "url": "https://downloads.example.com/si/109/setup.exe?token=temporary"
  },
  "signedManifest": {
    "keyId": "release-key-2026",
    "payloadBase64": "<base64 编码的原始 manifest JSON UTF-8 字节>",
    "signatureBase64": "<对原始 payload 字节进行 Ed25519 签名的 base64>"
  }
}
```

其中 `payloadBase64` 解码后的发布清单示意：

```json
{
  "schemaVersion": 1,
  "releaseId": "windows-stable-109-universal",
  "appId": "simultaneous_interpreter",
  "channel": "stable",
  "appMode": "release",
  "platform": "windows",
  "arch": "universal",
  "packageLayout": "universal",
  "packageType": "inno-exe",
  "version": "2.3.9",
  "buildNumber": 109,
  "releaseSequence": 109,
  "minOsBuildX64": 17763,
  "minOsBuildArm64": 22000,
  "minBridgeProtocolVersion": 1,
  "sizeBytes": 123456789,
  "sha256": "<64 位十六进制 SHA-256>",
  "expiresAt": "2026-12-17T00:00:00Z"
}
```

版本号、大小和 SHA-256 必须由最终发布产物产生。先完成安装器代码签名，再计算哈希并签发清单，最后发布版本索引；同一 `releaseId` 的文件内容不可覆盖。发布私钥仅保留于发布系统，Flutter 固定可信公钥及可轮换的 `keyId` 集合。

清单采用“原始字节签名”，Flutter 验证原始 payload 后再解析 JSON，避免前后端重新序列化导致签名不一致。拒绝重复 JSON key、未知 schema 和非法字段。动态 CDN URL 放在签名清单之外，便于刷新授权；本地始终以签名清单中的哈希约束最终文件，并另行限制允许的下载域名和重定向。

### 4.2 检测时机与失败策略

- Web 初始化后检测一次；“检查更新”按钮可主动触发。定时检查可设为 6 小时并增加随机抖动，避免集中请求。
- 检测失败不影响普通同传业务，按退避策略重试，界面提供手动重试。
- `mandatory` 表示业务最低版本策略，不等于可强制关闭正在进行的会话，也不绕过平台权限。若必须阻断旧版访问，应由服务端同时执行最低版本限制。
- 在线 URL 页面与内置 Web 资源都可能用于本工程。远程 Web 新协议上线时仍需兼容旧 Flutter；通过 `getFlutterVersion` 的扩展能力字段协商降级，旧宿主缺失字段时保留原平台流程。

## 5. JS Bridge 协议

### 5.1 保留 Android 约定并增量扩展

沿用 `getFlutterVersion`、`appUpdate` 两个原生参数 handler，Flutter → Web 继续使用 `receiveFlutter`。不新增 `getInfo` handler 或另一套 RPC。成功通过插件 Promise 返回原始 JSON，失败 reject；异步任务通过事件通知。`taskId` 和 `operationId` 是业务字段。

#### 版本与能力查询

`getFlutterVersion()` 继续无参调用。新 Windows 宿主同时返回版本对象并推送 `version` 事件，兼容现有监听方式。对象保留 `{version,build,channel}`：其中 `build` 沿用 Web 字符串字段，新增数字 `buildNumber`；`channel` 保留既有分发语义，正式 Windows 独立分发可约定为 `pnuts`，不填入 `stable`。

扩展字段包括第 4 节的 `platform/osArch/processArch/appMode/installationMode/packageLayout/releaseSequence`，以及 `updateChannel`、`bridgeProtocolVersion` 和 `capabilities`。`installationMode` 可取 `installed / portable / development / unknown`；未知模式关闭直接安装能力。

建议 `capabilities` 包含 `canDownload`、`canResume`、`canInstall`、`canOpenUpdatePage`、`requiresAppExit`、`supportedPackageTypes`、`supportsInstallCommand`。新 Web 可直接等待 Promise；旧 Android 宿主只发事件时继续监听 `version`，不能要求所有旧宿主立刻返回扩展对象。能力缺失时不尝试新安装指令。

#### 更新操作

`appUpdate` 严格接收一个对象，保留 `{url,key}`，增加 `action` 和任务元数据。**`key` 始终是目标版本号；`action` 才是操作类型，不能将旧 key 映射为 download/install。** 缺省 `action` 仅表示下载请求，不隐式安装。未知 action 明确拒绝。

| action | 参数 | 返回 / 行为 |
| --- | --- | --- |
| `download`（可省略 action） | `url, key`，新增 `operationId, signedManifest` | 校验后快速创建/复用任务，返回状态快照；不等待下载完成 |
| `getState` | 可选 `taskId` | 指定任务或当前任务快照；无任务时返回 `task:null` |
| `subscribe` | 无额外参数 | 为当前文档订阅，原子地返回当前任务快照 |
| `unsubscribe` | 无额外参数 | 移除当前文档订阅 |
| `pause` | `taskId` | 中止网络传输，保留部分文件并进入 `paused` |
| `resume` | `taskId`，可选新 `url` | 恢复下载；新 URL 必须仍对应同一签名文件身份 |
| `cancel` | `taskId` | 取消尚未交接的任务，清理部分文件或已下载包 |
| `install` | `taskId, key, operationId` | key 与任务版本必须一致；仅在 `readyToInstall` 时受理，不接收安装 URL 或本地路径 |
| `defer` | `taskId` | 记录暂缓并保留就绪包，不自动预约安装 |

`download` 的 `key` 规范化后必须与签名清单版本一致。`key` 只用于兼容和展示，不能替代 `releaseId + sha256` 唯一标识，同版本不同 build 仍应按真实包身份判断。

校验应在 Bridge 超时内完成，网络下载和大文件校验放到异步任务。重复 `operationId` 返回原有受理结果；若内容改变则报错。相同 `releaseId + sha256` 复用任务；已有不同包的活动任务时返回 `TASK_CONFLICT`。旧调用没有 operationId 时，待解析出可信发布身份后也按同一规则去重。

### 5.2 调用示例

```js
// 已完成 flutterInAppWebViewPlatformReady / SDK ready；监听在查询前注册。
const callNative = (name, ...args) => {
  const bridge = window.flutter_inappwebview;
  if (!bridge?.callHandler) throw new Error('BRIDGE_NOT_READY');
  return bridge.callHandler(name, ...args); // 必须保留返回的 Promise。
};
const updateCall = data => callNative('appUpdate', data);
const info = await callNative('getFlutterVersion');
// Web 用 info 向发布服务检测更新；此处 release 为服务端返回值。
const task = await updateCall({
  action: 'download',
  key: release.version, // 现有 latestVersion 对应的目标版本。
  operationId: crypto.randomUUID(),
  url: release.download.url,
  signedManifest: release.signedManifest
});

// 仅在用户选择“立即安装”后调用，taskId 来自 Flutter。
await updateCall({
  action: 'install',
  taskId: task.taskId,
  key: task.key,
  operationId: crypto.randomUUID()
});

// 用户选择“稍后安装”时调用；下载完毕本身不会执行 install。
await updateCall({action: 'defer', taskId: task.taskId});
```

上述安装、暂缓示例是互斥的用户操作分支，实际接入时绑定各自按钮，不能顺序自动执行。

示例中的 `release` 是 Web 适配层统一后的对象，`version` 来自已验证发布信息，不直接假设第 4 节的原始 API 响应存在顶层 version。用户重复点击或因超时重试同一操作时复用已生成的 operationId。

### 5.3 进度兼容、状态事件与刷新恢复

保留原有 `apkDownloadProgress`，即使 Windows 下载的是 EXE，也将其视为兼容事件名。`data.key` 回传目标版本；`data.progress` 继续为 **0～100**，不能把 0～1 的小数直接送给现有 Web。新宿主可增加 taskId/revision/state，旧 Web 会忽略额外字段：

```json
{
  "key": "apkDownloadProgress",
  "data": {
    "key": "2.3.9",
    "progress": 42.47,
    "taskId": "native-generated-task-id",
    "revision": 37,
    "state": "downloading"
  }
}
```

外层 key 是事件类型，data.key 是版本，两者不能混淆。兼容事件只用于下载百分比展示；新增 `appUpdateStatus` 承载完整生命周期和错误。两者由同一份原生任务快照派生，不各维护一套进度。完整状态事件的 `event.detail` 示例：

```json
{
  "key": "appUpdateStatus",
  "data": {
    "taskId": "native-generated-task-id",
    "releaseId": "windows-stable-109-universal",
    "key": "2.3.9",
    "revision": 37,
    "state": "downloading",
    "downloadedBytes": 52428800,
    "totalBytes": 123456789,
    "progress": 42.47,
    "bytesPerSecond": 1048576,
    "etaSeconds": 68,
    "error": null,
    "updatedAt": "2026-11-17T02:00:00Z"
  }
}
```

`revision` 为任务内持久化的单调递增序号。Web 对同一任务忽略较旧或相同 revision，避免订阅快照与事件先后到达造成界面倒退；已切换任务后忽略旧 taskId 事件。所有修改操作也返回同结构快照。

Web 初始化必须先注册事件监听，再调用 `subscribe`，该操作在同一协调器内原子执行“订阅 + 读取当前快照”。组件卸载时移除监听并调用 `unsubscribe`；导航时 Flutter 也主动移除旧文档订阅。不能在订阅和读状态之间漏掉完成事件。

正常进度最多每 250 ms 推送一次，状态切换立即推送。对外两个事件的 `progress` 均为 0～100，内部需要 0～1 时仅在原生适配层转换。`etaSeconds` 无法估算时为 null。`totalBytes` 采用已验证清单中的大小；无可信大小的未来协议才允许返回 null、展示不定进度。不要直接把 206 响应的剩余 Content-Length 当成完整文件大小。

传输达到 100% 后状态进入 `verifying`；只有 `readyToInstall` 才启用安装按钮。JS 事件仅作通知，发送成功不表示网页已处理，任务状态以 Flutter 的持久化快照为准。

导航、刷新或 WebView 崩溃不取消下载。新页面重新 ready、订阅后恢复进度；应用进程被结束时第一阶段不承诺继续下载，下次启动恢复为 `paused`，由 Web 决定恢复。

新 Web 应让 `appUpdateStatus` 成为任务状态的唯一写入源；原 `apkDownloadProgress` listener 仅服务旧能力通路，不能再无条件覆写新任务的 store。按 taskId 过滤，并检查进度为有限数值后限制到 0～100；删除新通路中“小于 1 强行变成 1”的展示逻辑。一个全局更新 store 负责订阅，弹窗只读状态，避免多个弹窗重复写入进度。

### 5.4 Web 最小改造与渐进接入

| 位置 | 建议调整 |
| --- | --- |
| `useAndroid.ts` / 拟新增 `useAppUpdate.ts` | 保留已有 Android 分支，提取公共版本/事件工具；Windows 根据能力发出带 action 的请求，从发布服务取得 EXE 地址，不能复用 `${brand}.apk` |
| `deviceData.ts` / 更新 store | 保留既有字段，新增 updateTask、taskId、state、error、capabilities、updateChannel；flutterVersion 只在原生确认后改变 |
| `updateNotification/index.vue` | 为 Windows Flutter 增加专用分支，优先使用 `isWindowsFlutterApp()` 和能力判断；不要全局修改 isWebviewApp，否则会影响支付、设备等无关流程 |
| 同组件按钮与计算属性 | 以任务 state 驱动按钮：可下载、下载中、校验中、就绪后立即/稍后安装；不能再以 `[0,100].includes(progress)` 推导可安装或重新下载 |
| 同组件检测入口 | Windows Flutter 使用原生版本作为 currentVersion，不使用 `app_version_confirmed`；按能力放行，保留其他旧桌面通路的分流 |
| `getVersionInfo` 适配器 | Windows Flutter 查询真实 Windows 包信息，避免经 getPlatformParam 被映射为 web；保留品牌与服务地址选择机制 |
| 初始化 | 先 ready，再注册版本/状态监听，查询 getFlutterVersion 并 subscribe 恢复；仅有版本字段的旧宿主不调用新操作 |

保留现有“此版本不再提醒”的提示策略，但按 appId/平台/发布轨道隔离忽略记录，避免 Android、Web、Windows 共用一个忽略键。“后台更新”只关闭弹窗；“稍后安装”调用 defer；两者都不等于忽略目标版本。`isForceUpdate` 只决定提示/访问策略，当前 `updateApp(options)` 并未消费传入的 isForceUpdate，不能把它当作原生安装授权。

兼容边界：

1. **旧 Android 宿主 + 原 Android Web 分支**：保留原调用，不追加新 action，也不因本方案改变原生行为。其是否自动安装需另审原生实现。
2. **新 Windows 宿主 + 旧 `{url,key}` 请求**：可将缺省 action 解释为 download，但只接受匹配平台的可信发布包。若没有 signedManifest，只有在原生实现了固定可信发布服务解析、拿到并验证同一发布身份时才允许下载；尚无该服务则明确报 `RELEASE_METADATA_REQUIRED`，不静默接受任意 URL。
3. **新 Windows 宿主 + 新 Web 分支**：复用 handler、版本与进度事件，增加完整状态及显式 install。未收到 install 永不自动安装。
4. **旧 Windows 宿主 / 普通浏览器**：缺少能力时显示手动更新入口，不尝试用 Android APK 地址兜底。

只实现名称兼容无法让旧 Windows 页面自动获得安装控制：旧页面既排除了 Windows 原生分支，也没有安装按钮。需要上述有边界的 Web 调整。旧 Android 流程若要同步改成“下载后等待 Web 安装指令”，也必须配套升级其原生端并用能力字段区分。

## 6. 原生任务状态机

```mermaid
stateDiagram-v2
    [*] --> queued
    queued --> downloading
    downloading --> paused: 暂停 / 进程中断后恢复
    paused --> downloading: resume
    downloading --> verifying: 文件接收完成
    verifying --> readyToInstall: 校验通过
    readyToInstall --> readyToInstall: defer
    readyToInstall --> preparingInstall: install
    preparingInstall --> readyToInstall: 忙碌 / 交接失败
    preparingInstall --> installerLaunched: 辅助进程接受交接
    installerLaunched --> awaitingRestart: 安装器成功完成
    awaitingRestart --> installed: 新版本实际启动且版本匹配
    installerLaunched --> cancelled: 安装器取消
    installerLaunched --> failed: 安装器失败
    queued --> failed
    downloading --> failed
    verifying --> failed
    queued --> cancelled
    downloading --> cancelled
    paused --> cancelled
    readyToInstall --> cancelled
    failed --> queued: 可重试且仍使用同一发布身份
```

`installerLaunched` 表示安装已交给独立辅助进程，可能仍在等待主进程退出，不能对用户宣称安装完成。`preparingInstall` 之后不再提供任意取消或换包；交接失败需要显式回退状态。

建议任务持久化字段：`taskId`、发布清单、包哈希、当前状态、revision、字节数、ETag/Last-Modified、内部文件路径、受理操作记录、暂缓时间、安装尝试标识及结果。使用临时文件写入后原子替换保存，不把频繁 UI 进度逐帧落盘。

下载包保存在当前用户的本地应用数据目录，例如 `%LOCALAPPDATA%\SimultaneousInterpreter\updates\<taskId>\`，不放在安装目录、共享盘、Web 静态目录或易被清理的通用临时目录。最终路径由原生生成，不接受 Web 指定本地路径。工作文件用 `.part`，校验后再原子重命名。

恢复时若记录为 `downloading` 则检查部分文件后转 `paused`；记录为 `verifying` 则重新校验；记录为 `readyToInstall` 也需重新检查包。保留就绪包不等于保留安装授权，下一次启动仍需 Web 的新 `install` 指令。

## 7. 下载、完整性与来源控制

### 7.1 下载实现

第一阶段可使用 Dart `HttpClient` 流式写入文件，或在项目评估后采用成熟 HTTP 库；选择哪一种都要显式实现任务状态、取消、Range 和文件校验。不要把整个安装包读入内存，也不要通过 JS Base64 传输安装包。

1. 接收任务时验证发布清单签名、版本、渠道、模式、架构、OS 和允许的 URL；下载前检查空间。按“剩余下载量 + 安装展开空间 + 余量”估算，并捕获写入失败。
2. 下载设置连接和无数据超时，例如连接 15 秒、连续 30 秒无数据则断开；不以固定短总超时中断大包。请求 `Accept-Encoding: identity`，避免压缩传输造成字节计数和 Range 混乱。
3. 可恢复任务发送 `Range: bytes=<已有大小>-`，配合强 ETag 的 `If-Range`；无可靠验证器时重新下载更稳妥。
4. 收到 206 时检查 `Content-Range` 起点、完整大小和对象身份；收到 200 说明未续传，截断后重新写，不能追加完整文件。
5. 收到 416 时，仅当本地大小等于可信清单大小才尝试完整校验；否则清理部分文件重下。最终大小和哈希始终必须匹配。
6. 对临时网络错误、部分 5xx 使用有限退避重试，例如 1/2/4 秒并加抖动；429 尊重合理范围内的 Retry-After。磁盘满、签名或哈希失败不无限重试。
7. CDN 授权过期时进入 `paused` 并上报 `DOWNLOAD_URL_EXPIRED`。Web 重新向服务端获取地址，再通过 `resume` 提交；原生不更换 taskId、包身份、哈希及发布版本。
8. 下载完成后关闭并落盘文件，异步执行完整校验；失败文件禁止运行，损坏的部分文件应删除或隔离。

服务器/CDN 应支持 Range、稳定 ETag 和不可变文件路径；不支持 Range 时仍可全量重下，不影响正确性。下载日志仅记录脱敏 URL，不能记录 token 或完整授权头。第一阶段尽量使用短期签名 URL，不把任意 Web 提供的鉴权头、代理设置传给原生。

### 7.2 必须保留的原生验证边界

- 生产下载仅允许 HTTPS 和原生配置的发布域名/路径范围；禁用客户端自动重定向或逐跳验证 Location，限制次数，拒绝降级、file、data、UNC 和非预期内网地址。开发 HTTP 只可在显式开发模式独立开启。
- 更新 handler 只对获准顶层业务文档启用，拒绝 iframe 和任意开发页面；注册表生命周期绑定当前文档。Windows 插件实际可提供的来源/主框架信息需实测，不能仅凭 JS 自报 origin 判断权限。即使 Web 已获准，仍要验证签名发布信息。
- 校验完整大小和 SHA-256；单独校验 Web 同时提交的 URL 与哈希不能证明发布者身份，必须配合可信签名清单。
- Windows 安装器建议做 Authenticode 签名，通过 `WinVerifyTrust` 验证信任，并额外校验被允许的签名发布者身份；证书轮换预留多公钥策略。API 返回值仅 0 视为验证成功。[Microsoft 文档](https://learn.microsoft.com/en-us/windows/win32/api/wintrust/nf-wintrust-winverifytrust)
- 当前项目安装包尚未完成代码签名。生产标准建议“签名清单 + 安装器签名”；内测暂用未签名安装器时，必须显式采用只允许有效签名清单的内测策略，记录能力限制，不能捕获验签失败后继续执行。
- 安装前原生重新检查包身份、签名及哈希，辅助进程同样核验交接文件及实际安装包，缩小校验后被替换的窗口。包目录限制为当前用户访问，不接受 Web 传入命令行、工作目录或可执行文件路径。
- 只允许比当前应用新的发布序号；持久化最高已接受序号，拒绝清单回放和普通请求降级。紧急回滚通过新的更高发布序号重新发布旧代码实现，避免开放通用降级入口。

## 8. Windows 安装交接方案

### 8.1 安装前检查

Web 点击“立即安装”时可先提醒“安装将退出所有窗口”。Flutter 在受理时仍独立检查：

1. 当前任务属于本应用/渠道/模式，状态为 `readyToInstall`，包存在且仍通过校验。
2. 当前没有安装任务，磁盘和安装目录可用，目标安装布局兼容。
3. 录音、同传、会议或未保存工作已结束；无法安全结束则返回 `APP_BUSY`，保留已下载包，由用户结束业务后再次发出指令。不能仅信任 Web 的 `busy:false`。
4. Windows 主实例取得跨进程更新锁，检查其他运行实例。不同安装目录、Debug/Release 的锁和任务目录应隔离。

### 8.2 独立辅助进程

建议随安装包附带一个小型、可签名的 `update_helper.exe`，在安装前复制到更新工作目录运行，避免它自身也位于本次要覆盖的目录。需要补充构建、签名、打包及版本兼容验证；本工程当前没有该组件。

交接步骤：

1. Flutter 持久化安装尝试记录，包含随机 attemptId、原生生成的包路径、目标版本、安装目录标识、主进程 PID 及创建时间。记录与通信仅当前用户可访问。
2. 启动 helper，通过受限本地 IPC 完成就绪握手；helper 打开并保留主进程句柄，防止仅凭 PID 等待造成 PID 复用问题，并核验交接及包身份。
3. helper 就绪后，Flutter 快速返回安装受理结果，尽力发送状态；随后停止音频、释放全局快捷键和本地服务，执行真正的“退出全部窗口与引擎”。旧 WebView 的 Promise/最后一条事件可能因退出而丢失，不作为交接成功的唯一依据。
4. helper 等待目标进程退出并确认安装目录内的其他实例已退出，再运行安装器。退出超时不强杀同传进程，记录失败并提示重试；无法取得所有实例退出确认时不继续覆盖。
5. helper 以绝对路径和固定参数数组直接创建安装器进程，不经过 `cmd /c`、PowerShell 或拼接 Web 字符串。等待安装器结束，原子保存结果。
6. 成功后按经过验证的安装布局启动新版本；失败或取消时记录结果并尝试恢复旧应用。若安装已部分修改文件，不能保证旧程序可运行，应展示安装器日志位置和人工修复入口。

第一阶段采用**可见安装向导**，helper 固定传入 `/NORESTART`、`/NORESTARTAPPLICATIONS`、内部日志路径及约定的重启退出码。Web 负责安装前提示与下载界面；应用退出后由安装器展示安装进度，不向已销毁的 WebView 上报虚构进度。

现有安装器 `[Run]` 带 `postinstall skipifsilent`，可见向导会提供“安装后启动”选项。实现 helper 管理重启时，需要在安装器新增仅用于更新模式的启动参数/检查条件，关闭该次 `[Run]`，避免重复启动；这是待实现的改造。安装器 `RestartApplications=no` 不能替代该调整。

后续需要无向导模式时，可在实测后加入 `/SILENT`，或 `/VERYSILENT /SUPPRESSMSGBOXES`；始终保留 `/NORESTART`。这些参数的含义、不可抑制弹窗和重启行为以 [Inno Setup 官方命令行文档](https://jrsoftware.org/inno-setup/documentation/topic_setupcmdline.htm) 为准，不能假设设置 silent 就绝无系统或脚本弹窗。

### 8.3 与现有安装器的衔接

- 沿用 Release 的稳定 `AppId`、当前用户安装目录及卸载记录；Debug 使用已有独立身份。不要为每个版本生成新的 AppId。
- 当前 `CloseApplications=yes` 可作文件占用处理的最后一层机制，但不能代替应用主动保存和退出；不要开启强制关闭。该机制基于 Windows Restart Manager，详情见 [CloseApplications](https://jrsoftware.org/inno-setup/documentation/topic_setup_closeapplications.htm)。
- universal 安装器按系统架构选择 `bin/x64` 或 `bin/arm64`，helper 重启目标必须由已验证的安装布局派生；单架构包则使用其安装根目录。禁止 Web 指定任意重启命令。
- 现有升级会替换包内 Web 资源及启动配置，发布前必须验证 `startup.json` 的预期行为。用户设置、日志、WebView 用户数据和更新记录应存放安装目录之外，不能随安装包覆盖。
- 便携版或未知安装模式不直接运行安装版覆盖原目录，返回 `UNSUPPORTED_INSTALL_MODE` 并提供官方发布页。

### 8.4 安装结果的确认

至少区分以下结果：安装请求受理、helper 交接完成、安装器完成、新版本实际运行。

helper 按 [Inno Setup 退出码](https://jrsoftware.org/inno-setup/documentation/topic_setupexitcodes.htm) 区分成功、用户取消及失败；非零默认失败，只有事先通过 `/RESTARTEXITCODE` 约定的自定义码可解释为“安装成功但需要系统重启”，例如约定为 3010。不能把 Windows MSI 的惯例码无条件套在 Inno Setup 上。

安装器成功后任务为 `awaitingRestart`；下次主应用启动，以实际 version/build/releaseSequence 核对目标版本，匹配才标记 `installed`。仍是旧版本则返回失败或待系统重启原因，不能只依赖“曾启动过安装器”。helper 崩溃、安装器仍在运行时，启动应用需先检查存活的安装尝试，避免并发运行和覆盖。

## 9. 错误及用户交互

| 错误码 | Web 建议处理 |
| --- | --- |
| `BRIDGE_NOT_READY` / handler 不存在 | 提示宿主不支持，提供官方下载入口 |
| `INVALID_REQUEST` | 提示请求无效并记录前端版本，不自动重复请求 |
| `RELEASE_METADATA_REQUIRED` | 获取目标平台的可信发布清单后重试，不能退回仅传 APK URL |
| `UNTRUSTED_SOURCE` / `INVALID_MANIFEST_SIGNATURE` | 阻止下载或安装，提示获取官方更新 |
| `INCOMPATIBLE_PACKAGE` / `PROTOCOL_UNSUPPORTED` | 重新检测匹配版本，必要时手动升级 |
| `TASK_CONFLICT` | 展示现有任务，明确取消后再换包 |
| `NETWORK_ERROR` / `DOWNLOAD_URL_EXPIRED` | 有限自动重试或刷新地址，允许手动恢复 |
| `DISK_SPACE_INSUFFICIENT` / `FILE_WRITE_FAILED` | 提示清理空间/权限问题，保留可恢复信息 |
| `PACKAGE_HASH_MISMATCH` / `PACKAGE_SIGNATURE_INVALID` | 禁用安装，丢弃损坏包并重新获取可信发布 |
| `APP_BUSY` | 提示先结束同传或保存工作，保留就绪包 |
| `INSTALLER_LAUNCH_FAILED` / `APP_EXIT_TIMEOUT` | 不报成功；保留包及诊断信息，允许再次安装 |
| `INSTALL_CANCELLED` | 提示安装已取消，重新校验后可再次安装 |
| `INSTALL_FAILED` / `VERSION_NOT_CHANGED` | 展示失败与修复入口，不自动反复安装 |

原生参数模式的失败通过 Promise reject 返回，具体结构化错误是否能完整穿过当前 Windows 插件需做契约验证；实现时统一保证可读取稳定错误码。异步错误通过快照中的 `error:{code,message,retryable}` 表达；`message` 不含内部路径及下载授权。

下载界面显示“下载中 → 正在校验 → 已准备好安装”，按钮分支为：下载中可暂停/取消，已就绪可立即安装/稍后安装，失败可按 retryable 恢复或重下。安装交接后禁用重复操作；用户关闭更新弹窗只隐藏界面，不能隐式取消任务或触发安装。

就绪包建议最多保留 7 天，仅在无安装占用时清理；过期后变为已失效状态，Web 重新检测及下载。清单到期后不再接受新的安装，需重新获取有效发布授权。保留失败诊断与近期安装结果，例如 30 天，日志脱敏。

## 10. 其他平台的扩展边界

| 平台 / 渠道 | 能否直接采用本地包安装 | 建议 |
| --- | --- | --- |
| Windows 独立分发安装版 | 可以，需退出应用并使用安装器 | 本文第一阶段方案 |
| Windows Store / MSIX | 应走对应分发与更新机制 | 单独实现适配器，不直接复用 Inno EXE 流程 |
| macOS 独立分发 | 需要签名、公证与应用替换机制 | 有 runner 后优先评估成熟原生更新器，Web 保留检测和用户确认入口 |
| macOS App Store | 应走商店机制 | 提供商店跳转能力 |
| Android 独立分发 APK | 可下载后请求系统安装，通常需要用户授权确认 | 校验包名、签名与 versionCode；通过 content URI 交给系统安装器 |
| Android Google Play | 应优先用 Play In-App Updates | 不能默认套用自行下载 APK 的流程 |
| iOS App Store / TestFlight | 普通应用不能任意下载 IPA 后自行覆盖安装 | 通过对应商店/测试分发入口升级，能力中关闭直接包安装 |

Android 8+ 安装未知来源应用前需检查 `canRequestPackageInstalls`，相关权限不等于静默安装授权，见 [Android PackageManager 文档](https://developer.android.com/reference/android/content/pm/PackageManager#canRequestPackageInstalls())。Apple 的 App Store、TestFlight、企业等属于不同分发方式，不能按同一下载执行流程处理，见 [Apple 分发方式说明](https://help.apple.com/xcode/mac/current/en.lproj/dev31de635e5.html)。特殊地区和企业分发单独评估，不纳入当前 Windows 交付范围。

## 11. 工程拆分、实施顺序与验收

### 11.1 建议模块

按要求在 `packages/app_update` 独立组织；现有 `modules` 不迁移：

```text
packages/app_update/
  lib/interpreter_app_update.dart
  lib/src/domain/              # 发布清单、任务、状态与错误
  lib/src/application/         # 协调器、幂等控制、安装门禁
  lib/src/infrastructure/      # 下载、存储、签名及哈希校验
  lib/src/presentation/        # appUpdate raw handler 与状态订阅
  windows/                    # 安装辅助进程、哈希和发布者验证
apps/desktop/lib/src/platform/windows/
  ...                         # 主实例原生通道、安装模式与业务退出适配
apps/desktop/windows/
  ...                         # helper、跨进程锁及受限 IPC
tool/windows/installer.iss      # 更新模式启动条件与签名配置
```

更新协调器在应用启动时创建、退出时释放。WebView 层只绑定 handler 和事件订阅，不持有任务生命周期；不修改通用 Bridge 的 RPC 协议。主实例统一管理任务，副窗口通过宿主原生通道读取状态，复用现有跨 engine 通信的组织方式。

### 11.2 推荐实施顺序

1. **版本和发布契约**：补齐真实应用信息、安装模式识别；服务端固定版本顺序、包布局、签名清单及不可变下载地址。
2. **下载闭环**：实现 `getFlutterVersion` 兼容查询与 `appUpdate` 的 `download/getState/subscribe/pause/resume/cancel/defer`、双事件适配、持久化、校验及刷新恢复；这一阶段明确不执行安装。
3. **安装闭环**：开发 helper、跨进程锁、全应用退出、安装器更新模式、结果恢复和版本核对，接入 `install`。
4. **Web 联调**：按钮与状态机、幂等重试、旧接口兼容、灰度和失败回退入口。
5. **发布验证**：先内测，再小范围灰度；安装包签名、发布公钥及恢复路径验证完成后开放正式渠道。

### 11.3 验收用例

| 类别 | 必须验证的结果 |
| --- | --- |
| 标准流程 | Web 检测 → 原生下载 → Web 收到进度 → 校验 → 明确安装 → 新版本启动确认 |
| Android 约定复用 | `key` 始终为目标版本；两类进度事件都使用 0～100；`version` 的 build/channel 与旧 store 类型兼容 |
| Windows Web 分流 | 使用原生版本并查询 Windows 包，不进入 Web 确认版本分支、不请求 APK；旧 Android 分支保留 |
| 双事件并存 | 进度和状态事件同源；旧监听不会覆盖新任务状态；过期任务与乱序 revision 不引起 UI 回退 |
| 安装控制 | 下载 100% 不安装；校验期间拒绝安装；稍后安装与重启均不自动安装 |
| 网络恢复 | 断网、超时、URL 过期、Range 206/200/416、服务器不支持续传时均不产生拼接损坏包 |
| 文档生命周期 | 刷新、导航、窗口关闭/重建不丢任务，新页面能恢复最新状态且不收到其他来源任务 |
| 多实例与幂等 | 两窗口、两 engine、重复点击和 Promise 丢失重试只创建一次下载/安装 |
| 安全 | 不可信清单、哈希/签名错误、跨渠道/模式/架构、降级、恶意 URL/重定向、iframe 均被拒绝 |
| Windows 退出 | 关闭到托盘不算退出；同传忙碌不强杀；所有占用进程退出后才安装 |
| 安装失败 | 安装器取消、被安全软件阻止、helper 崩溃、空间不足、需要重启均有持久化结果和恢复提示 |
| 包布局 | x64、ARM64、universal 按现有布局升级，验证自定义安装目录、中文/空格路径和快捷方式 |
| 数据与资源 | 用户设置及 WebView 数据保留，包内 Web 资源和 startup.json 行为符合发布约定 |
| 能力降级 | 便携版、开发版、未知安装模式和普通浏览器进入手动升级入口 |

单元测试覆盖状态迁移、幂等、清单验证及版本规则；HTTP 集成测试使用可控制 Range/断连的测试服务；Windows 安装与恢复在可还原虚拟机中验证。真实下载吞吐量与安装结果不能仅靠模拟 Bridge 测试判断。

实施前仍需业务确认：现有版本接口是否扩展 Windows 包与签名清单、后端 Windows 平台枚举、正式发布域名和签名密钥管理、是否需要兼容仅 `{url,key}` 的旧请求、是否允许升级时主动结束会话，以及后续是否需要无向导安装。`key` 的目标版本语义和进度百分比已由 Web 源码确认。这些不影响按本方案先实现下载与状态恢复闭环。
