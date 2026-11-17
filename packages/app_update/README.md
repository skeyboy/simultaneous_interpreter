# interpreter_app_update

Web 驱动的 Windows 应用更新模块，位于 `packages/app_update`，已加入根 Dart workspace。主 engine 创建唯一服务，所有窗口通过原生通道访问同一任务；更新任务不随 WebView 刷新而取消。

## 已实现

- 保留 Android Web 约定：`getFlutterVersion()`、`appUpdate({url,key})`、`version` 和 `apkDownloadProgress`。key 为目标版本，progress 为 0～100。
- 下载、暂停、恢复、取消、暂缓、任务快照及订阅；受理后快速返回，后台流式写盘。
- 强 ETag + Range 续传、HTTP 200 重新写入、416 重新全量请求、有限网络重试；签名 URL 过期后由 Web 刷新。
- Ed25519 发布清单验签，平台、架构、模式、轨道匹配，发布序号防降级；文件大小和 SHA-256 校验；Windows 安装器 Authenticode 信任及证书 SHA-256 指纹校验。
- 持久化任务、原子替换状态、操作幂等、刷新后恢复及重启后重验就绪包；下载 URL 凭据不写入任务文件。
- 显式 install 后，独立的 `update_helper.exe` 等待应用退出，重新验证并锁定安装包，运行 Inno Setup，记录结果并启动新版本；下次启动核对实际版本。

第一阶段支持安装版同布局全量升级。便携版可下载，不能直接覆盖安装；跨布局、跨架构迁移、差分更新及其他平台安装尚未实现。没有 install 指令不会安装，defer 及应用重启都不会自动安装。

## 构建配置

复制 [配置示例](config/defines.example.json)，填入正式值：

```powershell
./tool/package_windows.ps1 -Architecture arm64 -AppUpdateDefines C:/release-config/app-update.json
```

也可在 `apps/desktop` 构建时使用 `--dart-define-from-file=<绝对路径>`。SkipBuild 不能变更编译配置。配置只含公开信息，发布私钥保留在仓库之外。

| 配置 | 用途 |
| --- | --- |
| APP_UPDATE_PUBLIC_KEYS | JSON 对象字符串：keyId → base64 Ed25519 32 字节公钥；可配置多个轮换密钥 |
| APP_UPDATE_SIGNERS | 安装器签名证书 SHA-256 指纹，64 位十六进制，多个以逗号分隔；不是安装包哈希 |
| APP_UPDATE_HOSTS | HTTPS 下载域名白名单，默认 cdn.pnutsai.com；逐跳验证重定向 |
| APP_UPDATE_WEB_ORIGINS | 获准控制更新的远程 HTTPS origin，逗号分隔；内置业务资源自动获准，任意开发目录及 demo 无此权限 |
| APP_UPDATE_CHANNEL | 发布轨道，默认 stable；与 version.channel 的 pnuts/google 分发语义区分 |

未配置公钥或安装器证书指纹时 canDownload=false；无法识别安装版时 canInstall=false。不提供正式环境跳过验签开关。

Windows 版本直接来自构建版本及系统架构。安装版通过 HKCU Inno Setup 卸载项 InstallLocation 与当前根目录匹配识别；Debug/Release 身份隔离。releaseSequence 初始以 buildNumber 为基线，之后持久化最高接受序号，因此发布应让 build 与发布序号采用同一全局单调递增序列。

下载前按安装包大小的 4 倍加 64 MiB 预估所需空间，写入异常仍会终止任务。安装前保守拒绝仍有业务副窗口或曾获准使用麦克风的当前文档；停止录音后需导航/刷新以释放该文档的安装门禁，JS 不能自行清除此标志。其他进程中运行同安装目录应用时也拒绝安装。

## Web 接入

宿主在顶层文档开始加载时注入 `window.interpreterAppUpdate`，不改写 callHandler 或旧 Android hook。使用前仍需等待 Bridge ready：

```js
await interpreter.ready(); // 现有 SDK，或等待 flutterInAppWebViewPlatformReady。
const updates = window.interpreterAppUpdate;
const stop = await updates.subscribe(task => {
  renderUpdateState(task); // state 驱动 UI；readyToInstall 才能安装。
});
const release = await updates.check('https://your-api.example.com/app-updates/check');
// 用户点击下载后调用；同一操作重试复用 operationId。
if (release.hasUpdate) await updates.download(release, crypto.randomUUID());
// 用户点击安装：await updates.install(task.taskId, task.key, crypto.randomUUID());
// 用户暂缓安装：await updates.defer(task.taskId);
// 页面卸载时：stop();
```

check() 在 Web 内执行 GET fetch，提交平台、架构、当前版本、模式、布局和发布轨道。后端需配置同源或 CORS；浏览器 TLS 和登录边界保留。支持直接 release 或 `{code:0,result:release}`，release 包含 hasUpdate、download.url、signedManifest。若扩展原 `/api/versionManagement/latestVersion`，业务 Web 可沿用原检测及 brandCode 参数，得到 release 后调用 download()，不必使用通用 check()。

check() 解码清单版本仅用于展示和请求拼装，可信性由 Flutter 验证。原更新弹窗仍需按能力接入 Windows 分支与独立安装按钮；模块不会自动执行旧弹窗的 Android updateApp()，也不能继续使用 APK 地址。

底层接口同样保留：

```js
await window.flutter_inappwebview.callHandler('appUpdate', {
  action: 'download', url, key: targetVersion, signedManifest, operationId
});
```

缺省 action 等同 download，但仍须 signedManifest；仅 `{url,key}` 且没有可信发布元数据时返回 RELEASE_METADATA_REQUIRED。完整操作及元数据见 [设计方案](../../docs/app-update-plan.md)。

安装前宿主检查实际业务窗口及麦克风授权文档。存在其他业务窗口时先关闭；本阶段对已获麦克风权限的当前文档采用保守门禁，需要结束业务并刷新/关闭该文档后才能安装，JS 不能直接传 busy=false 绕过。后续可由实际音频服务提供更精确的原生忙碌状态。

任务存储位于 `%LOCALAPPDATA%/SimultaneousInterpreter/updates/<appMode>/<安装路径摘要>/`。损坏状态文件隔离保存；有效任务重启后暂停，Web 提供新地址再恢复。就绪包重启后重新验证，不继承安装授权。目前没有就绪包或历史诊断目录的自动定期清理，可用 cancel 显式删除当前任务文件。

安装器使用可见向导与 `/APPUPDATE=1 /NORESTART /NORESTARTAPPLICATIONS /RESTARTEXITCODE=3010`，由 helper 单独重启应用。helper 通过继承的真实进程句柄等待退出，超时不强杀；再次验证哈希及 Authenticode 发布者后持有禁止写入/删除的文件句柄。Ed25519 清单在 Dart 层验签，helper 接收已验证任务的哈希与发布者固定值，不重复解析清单。Authenticode 使用本机系统信任及缓存链数据，目前不做联网吊销查询。

## 发布签名

先为最终 setup.exe 完成 Authenticode 签名，再签发发布清单：

```powershell
cd packages/app_update
dart run tool/sign_release.dart C:/releases/setup.exe C:/release-config/metadata.json C:/release-secrets/ed25519.json C:/releases/signed-manifest.json
```

metadata.json 字段遵循设计方案；工具自动生成 schemaVersion、sizeBytes、sha256。私钥文件格式为 `{"keyId":"release-key-2026","seedBase64":"<32 字节种子的 base64>"}`，不放入仓库。工具只输出公钥及产物路径。按 releaseId 发布不可变包地址。

## 安装与恢复约束

只有主业务窗口可修改任务，副窗口只读。同一安装目录有跨进程更新锁。安装前需关闭其他业务窗口；日志窗口不阻止升级。原生麦克风授权文档采用保守门禁，必须导航/刷新释放该文档后再安装，JS 不能通过 busy:false 绕过。

helper 使用受限继承句柄和实际进程句柄握手，不按 PID 等待。最多等待应用退出 60 秒，不强杀。安装器使用可见向导、`/APPUPDATE=1 /NORESTART /NORESTARTAPPLICATIONS /RESTARTEXITCODE=3010` 和内部日志路径。APPUPDATE 模式关闭安装器自身的启动选项，helper 负责单独启动应用；需要系统重启时不自动重启操作系统。

Authenticode 使用系统信任和缓存链信息，目前不做联网吊销查询。helper 再验哈希和发布者证书，并持有禁止写入/删除的文件句柄直到安装结束。Ed25519 清单在 Dart 层验签，helper 接收已验签任务的哈希和固定证书信息，不重复解析/验签清单。

任务保存在 `%LOCALAPPDATA%/SimultaneousInterpreter/updates/<appMode>/<安装路径摘要>/`。任务目录含 result.json 及 install.log。已就绪包可 cancel 清理；定期清理和诊断保留期限尚未实现。进程中断后恢复为 paused，需要 Web 提供新 URL；不会把短期 URL token 持久化。

## 验证

```powershell
cd packages/app_update
dart test
```

根目录执行 `node tool/test_app_update_client.cjs` 检查 Web 协议，统一 check.dart 已纳入两者。原生工具可独立验证：

```powershell
cmake -S packages/app_update/windows -B C:/app-update-native -A ARM64
cmake --build C:/app-update-native --config Debug
ctest --test-dir C:/app-update-native -C Debug --output-on-failure
```

模块测试使用临时文件、本地 HTTP 与测试签名密钥，不替换当前应用。Debug/Release 右键菜单均未新增更新入口。

2026-11-17 验证：22 项模块测试通过；Web 客户端协议测试、仓库统一检查与原生 CTest 通过；Windows ARM64 Debug 构建通过。真实 WebView 验证了版本查询/事件、能力返回、辅助进程产物、SDK 注入和未授权来源拒绝。测试工作区为 `C:/si-app-update-1117`，真实桥接报告为该目录下 `build/app-update-smoke.json`。

尚未使用正式签名安装包执行覆盖安装验收；正式启用需要发布服务返回可信 Windows 包元数据、配置生产公钥/证书指纹，并让业务 Web 更新弹窗接入 Windows 能力及安装按钮。x64/Release 安装升级也需在发布环境验收。
