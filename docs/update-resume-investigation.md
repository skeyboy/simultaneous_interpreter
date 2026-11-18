# 强制重启后更新下载卡住：排查与修复

日期：2026-11-18。

## 流程与下载位置

Web 发送 appUpdate({url,key}) → 原生创建/复用任务 → 下载 .part → 校验并改名为安装包 → 等待业务空闲 → helper 启动可见安装器 → 安装完成后重启和清理。

更新缓存根目录为 `%LOCALAPPDATA%/SimultaneousInterpreter/updates/<appMode>/<运行EXE路径摘要>/`，不是用户“下载”文件夹。根目录的 state.json 保存当前任务、ETag 和操作去重记录；每个 taskId 子目录保存 `<URL文件名>.part`、完整安装包、安装结果及日志。Debug/Release 与不同 EXE 路径隔离，换构建目录会进入不同缓存根目录。

下载期间强制终止进程后，启动读取 state.json，将 queued/downloading/paused 恢复为 paused。URL 的授权查询参数不持久化，因此此时等待网页提供有效 URL 是预期行为；异常在于再次请求后没有重新执行下载。

## 根因

已通过本地 HTTP 服务和真实进程强制终止回归，确认以下缺陷：

1. service.dart 的 operationId 去重先于下载恢复。同一操作命中持久化记录后直接返回任务快照，即使任务已因进程中断变为 paused，也不会创建新下载 worker。普通 URL 模式也受此分支影响。
2. 严格签名模式的同一 releaseId/sha256 请求直接返回，未区分 downloading 与 paused/failed。即使用新 operationId，也不能恢复该发布的任务。无 operationId 的普通 URL 模式此前已有同目标恢复分支，不属于这一缺陷。
3. 启动恢复只修正 downloadedBytes，未同步百分比、速率、ETA；磁盘分片与上次 checkpoint/UI 数值可能不一致。
4. 原生桥接只转发未来状态事件。重复请求若复用活动任务而不产生新事件，新网页可能拿不到立即的进度回传，尤其是只监听 apkDownloadProgress 的调用方。

这些是已复现的代码路径。没有取得测试现场卡住任务的完整 state.json 和请求日志，不能把其中某一分支断言为该次现场的唯一原因。HTTP Range 实现已有 ETag、Content-Range、200 覆盖和 416 回退校验，本次无需修改下载协议。

## 修复行为

- 当前 paused/failed 任务收到原 download/resume 操作的重放时继续执行恢复；operationId 被不同参数复用仍拒绝。活动任务、安装中及完成任务继续去重，避免重复下载或安装。
- URL 模式与签名模式统一使用恢复入口：停止旧 worker、验证元数据、接收有效 URL、校准分片进度，再进入 queued → downloading。已存在完整包时先校验，再进入自动安装流程。
- 同一签名发布可接收新验证通过的元数据，支持重新签发的有效期。
- 每次启动/恢复按真实分片长度计算进度，清空过期速率和 ETA，重置进度发布与 checkpoint 计时。
- 桥接受理后立即发送 appUpdateStatus 及适用状态下的 apkDownloadProgress，后续状态照常推送。

分片只有在强 ETag 与服务端 Range 响应有效时追加；缺少可靠 ETag 或服务端返回 200 时重新完整下载。授权过期仍通过 DOWNLOAD_URL_EXPIRED 提示网页刷新 URL，不持久化短期 token。

## 验证结果

独立验证目录：`C:/si-up-resume`。测试仅使用临时缓存与本地 HTTP 服务，不修改现有应用更新缓存。

| 检查 | 结果 |
| --- | --- |
| app_update 完整模块回归 | 40 项通过 |
| 桌面更新桥接回归 | 6 项通过 |
| 模块 lib/test 与改动桥接文件静态分析 | 无问题 |
| URL/签名模式 × 原/新 operationId 重启恢复 | 四种组合均恢复原 taskId，发出 bytes=10-，到达 100% |
| 存活分片重算百分比、清空速率/ETA | 通过 |
| 真实下载子进程强杀恢复 | 下载 10 字节后强杀；重启后原操作续传；最终字节一致；完成模拟安装交接 |
| 活动任务重复请求立即推送网页进度 | 通过，含旧 apkDownloadProgress 接口 |
| Web 更新客户端协议检查 | 通过：版本检测、自动安装能力、revision 与旧接口重试 |
| Debug assets 更新测试面板检查 | 通过：手动触发、进度/状态展示、无需 JS install、失败后重试 |

复跑命令：在 packages/app_update 执行 `dart test --reporter expanded` 与 `dart analyze lib test`；在 apps/desktop 执行 `flutter test --no-pub test/app_update_transport_test.dart` 和相关文件的 `flutter analyze --no-pub`；根目录执行 `node tool/test_app_update_client.cjs` 与 `node tool/test_app_update_demo.cjs`。提交前已重新执行全部 40 项模块测试、6 项桥接测试与这两项 Web 检查，全部通过。

日志保存在验证目录的 updater-tests.log、updater-analyze.log、bridge-tests.log、bridge-analyze.log。本轮未构建新安装包，未对真实远端 EXE 执行覆盖安装；完整安装交接使用 FakePlatform。

## 安装版复测步骤

1. 使用包含本次修复的新构建，触发更新并等进度大于 0、未到 100%。
2. 强制终止应用进程，以同一 EXE 路径重新启动，确保复用同一缓存根目录。
3. 再次更新同一 URL/版本；可使用原 operationId 或新 operationId，也可不提供 operationId。若下载授权已过期，由网页提供新 URL。
4. 应恢复同一 taskId 并继续产生进度。CDN 支持强 ETag/Range 时从分片位置续传，否则重新完整下载；完成后进入原有校验与可见安装向导流程。
