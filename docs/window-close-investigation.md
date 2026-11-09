# 多窗口关闭后调试连接断开排查

日期：2026-11-09。用户场景：创建多个窗口并关闭其中部分窗口，最后看到 system.ping / runtimeBridge 调用日志，随后 Lost connection to device / Exited。

## 证据与归因范围

这两条 RPC 日志表示请求已进入插件，并非错误堆栈。当前 Windows Application 日志没有找到对应的应用崩溃事件或 dump，因此不能仅凭最后一条请求日志确认具体崩溃位置。新增的旧代码实机回归关闭了 8 个带 pending RPC 的子窗口并以 0 退出，也未稳定重现用户此次异常。

代码审查确认两个原生生命周期缺陷，均与关闭窗口时机相关：

1. CustomPlatformView 析构调用异步 UnregisterTexture 后立即释放 TextureVariant / TextureBridge，渲染线程在注销完成前仍可通过旧 callback 访问已释放的对象。[Flutter 官方实现](https://api.flutter.dev/windows-embedder/flutter__windows__texture__registrar_8cc_source.html)明确将注销及 completion 投递到 raster 线程。
2. JS → Dart 的成功/失败回调捕获裸 InAppWebView 指针，WebView 销毁后若收到迟到响应，仍可能调用 evaluateJavascript。

修复针对这两处已确认的释放顺序缺陷；它们与报告的症状一致，但尚无 dump 证明此次断连一定由其中某一处造成。

宿主也存在销毁重入窗口：WM_DESTROY 先将 HWND 置空，再销毁 engine；engine 清理可能继续处理平台消息。旧 open 实现仅凭 HWND 为空就回收子窗口对象，可能在其 OnDestroy 尚未返回时再次删除它。新增 destroying 状态，回收时排除正在销毁的对象，整体退出也等待这类子窗口清理结束；退出期间不再允许创建新窗口。

## 修复

- 将纹理 callback state 与平台捕获对象的所有权分离。关闭时通过 mutex 断开 callback 对 bridge 的访问，迟到的渲染回调返回 null。
- TextureVariant 保留到异步注销完成；GPU descriptor 保存在独立状态中，保留原有 surface 引用计数契约。
- 停止捕获、解除窗口回调和释放 COM 捕获对象仍在平台线程执行，避免把界面资源释放转移到 raster 线程。
- 原生桥接响应使用弱生命周期 token，析构开始即失效；不会因迟到响应再访问旧 WebView。
- 补充 Debug 专用实机回归：每轮创建两个独立 engine，在 runtimeBridge 请求等待返回时逐个关闭；重复四轮后显式退出。测试接口不编入 Release。
- 每个测试窗口携带唯一 token，日志标记同时匹配窗口 ID 与 token，避免 HWND 重用时把旧日志误当成新请求。两项请求都开始后同时请求关闭，随后立即重建下一轮窗口。

## 复验

```powershell
# 从本地源码目录执行
cd C:\si\apps\desktop
flutter build windows --debug --dart-define=WINDOW_LIFECYCLE_SMOKE_TEST=true --dart-define=SKIP_DEV_PAGE=true
cd ..\..
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tool/test_windows_lifecycle.ps1
```

测试要求 8 个子 engine 实际关闭、pending 请求确实已开始、主进程保持可用，最后退出码 0。stdout/stderr 位于 apps/desktop/build/lifecycle-smoke-*。测试成功后重新执行不带 smoke 参数的 Debug 构建，恢复普通开发启动页。

与此同时修复共享盘入口：tool/run_windows.ps1 从 X: / UNC 同步到本地 C:\si 后运行，准备脚本拒绝网络盘目标；VSCode 应打开 windows-local.code-workspace。共享盘符号链接失败与运行中的窗口生命周期问题是两个独立故障。

本轮最终构建与测试结果见 validation.md。
