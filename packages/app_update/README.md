# interpreter_app_update

Windows 应用更新模块，位于 packages/app_update。当前按 Web 的既有 Android 风格接口工作：接收下载地址和版本号，原样下载，实时回传进度，下载后由应用自动进入安装和重启。

## 当前接口

```js
await window.flutter_inappwebview.callHandler('appUpdate', {
  url: 'https://cdn.pnutsai.com/download/app/interpreter-pnuts.exe',
  key: '2.3.2'
});
```

缺省 action 表示 download；不要求公钥、signedManifest、安装器证书指纹，也没有额外的更新页面来源白名单。URL 沿用 Web 传入值，不替换扩展名，不把 APK 改名伪装成 Windows 安装器。

下载阶段只写入原始文件并统计字节进度，文件名保留 URL 中的合法名称。下载完毕后，安装阶段才检查是否为 Windows EXE 文件；APK、其他不支持的扩展名或非 Windows 可执行内容会通过原生警告弹窗和 appUpdateStatus.error 提示，不执行安装。缓存的本地摘要仅用于防止下载后的文件被替换，不需要服务端提供哈希。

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
    I -->|是| K[启动 update_helper，退出应用全部窗口]
    K --> L[等待进程退出，执行下载的安装器]
    L --> M{安装结果?}
    M -->|成功| N[helper 重启应用，核对实际版本]
    M -->|取消或失败| O[记录原因，停止自动重复安装]
    M -->|需要系统重启| P[记录 awaitingRestart，等待用户重启系统]
```

Web 不需要再次发送 install。readyToInstall 是内部过渡或业务忙碌等待状态。安装器使用 /SILENT /SP- 自动执行安装，显示进度而不等待向导逐步确认；必要的系统权限提示仍需处理。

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

宿主也注入 window.interpreterAppUpdate，支持 download({url,key})、getState、subscribe、pause、resume、cancel。新文档先订阅再读取快照，按 taskId/revision 丢弃旧事件。页面刷新不取消原生下载；进程中断后的部分下载恢复 paused，需要提供新 URL 再 resume。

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

任务文件位于 %LOCALAPPDATA%/SimultaneousInterpreter/updates/<appMode>/<安装路径摘要>/，包含状态、result.json 和 install.log；短期 URL token 不落盘。已就绪任务重启后重验文件并自动继续，安装器取消的任务保留原因等待主动重试。尚无历史缓存自动清理策略，可显式 cancel 当前任务。

目前仍采用保守业务忙碌门禁：关闭其他业务副窗口，并在结束麦克风业务后刷新/关闭持有授权的文档。其他实例仍占用安装目录时拒绝安装。Release 安装版支持同布局全量更新，差分更新、其他平台和跨布局迁移未实现。

## 验证

模块目录执行 dart test，根目录执行 node tool/test_app_update_client.cjs；统一检查为 dart run tool/check.dart。原生辅助进程可独立使用 packages/app_update/windows 下的 CMakeLists.txt 构建。

测试覆盖 URL/key 无签名配置下载、下载原样保留 APK、仅安装阶段警告、自动安装、进度、恢复、忙碌重试和失败处理。真实 CDN 安装执行需由测试用户在 Debug 页面触发；不会在单元测试中安装远程软件。
## Debug 安装交接失败修复（2026-11-17）

下载 100% 后出现 INSTALLER_LAUNCH_FAILED 的已复现原因：Debug CRT 的 wcscpy_s 会将字符串结束符之后的缓冲区填为 0xFE，旧 helper 检查数组最后一格是否为零，将正常路径误判为非法参数并退出。现在按缓冲区边界查找结束符，并循环读取完整交接数据。

交接改为原生立即创建进程、Dart 异步轮询就绪信号（最长 10 秒），不再在 Windows 主线程阻塞等 3 秒。只有就绪后才上报 installerLaunched；错误保留启动阶段、Win32 错误或 helper 退出码。再次更新同版本时，helper 启动失败可复用已下载文件，不重复下载。

默认签名验证继续关闭。helper 通过 /SILENT /SP- 自动运行 Inno 安装器，完成后重新启动应用；需要提升权限时走操作系统正常的授权流程。

原生 CTest 增加普通握手、分段管道读取及未签名测试安装器自动执行/重启验证。旧 Debug helper 在有效参数测试中退出码为 2，修复后完整生命周期通过；测试安装器只写标记文件，不会修改真实应用安装目录。