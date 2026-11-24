# Windows 标题栏刷新

普通业务窗口在系统最小化按钮左侧显示刷新按钮。按钮使用原生可访问 BUTTON 控件、自绘线条图标和本地化提示；仅鼠标悬停时高亮，不绘制按下效果、边框或焦点框。WebView 创建前禁用，页面卸载后禁用。日志窗口保持系统标题栏，悬浮模式隐藏标题栏及刷新入口。

Windows runner 扩展标题栏，左上角不绘制标题文字，保留系统三键并交给 DWM 处理其命中。窗口标题仍用于任务栏和窗口识别。Flutter 内容区域和窗口尺寸 API 扣除扩展标题栏的像素，避免改变页面视口高度；布局使用当前窗口 DPI 和 DWM 实际系统按钮边界。

刷新图标按系统最大化/关闭图标的约 10 DIP 视觉尺寸绘制（圆弧半径 5 DIP，箭头 3 DIP）。最大化时，`WM_NCCALCSIZE` 保留顶部不可见的缩放边框，并从 `CaptionInset` 扣除该边框，避免刷新图标上移、裁切；内容区的屏幕起始位置保持一致。

刷新通过当前窗口独立的 `interpreter/page_actions` MethodChannel 调用 `refreshCurrentPage()`。该方法先检查有效的当前文档 URL，再执行 WebView `reload()`，保留路径、查询参数和锚点。对含锚点 URL 调用 `loadUrl()` 可能只触发页内导航，因此不能替代真正重载。刷新请求被拒绝时保留现有桥接会话，文档真正开始导航后沿用原有会话失效流程。

## 自动化验证

在本地副本（例如 `C:\si`）执行，避免共享盘 Flutter 插件符号链接和分析器问题：

```powershell
# 原生标题栏、尺寸/悬浮模式和窗口激活回归
powershell -File tool/test_windows_caption.ps1
powershell -File tool/test_windows_normal_restore.ps1
powershell -File tool/test_windows_activation.ps1

Push-Location modules/webview
flutter test --no-pub test/window_page_actions_test.dart
Pop-Location
Push-Location apps/desktop
flutter test --no-pub test/webview_session_test.dart test/global_window_drag_test.dart
Pop-Location
```

真实 WebView 集成测试自行提供本地 HTTP 页面，启动 Debug 应用，通过 VM 服务扩展触发原生 `BM_CLICK`，验证真实按钮消息、Dart 回调、WebView 重载和服务端页面请求。三个刷新请求都必须保留 `/current?keep=1#route`。测试结束自动关闭所启动的应用和 HTTP 服务，不注入桌面输入。

```powershell
Push-Location apps/desktop
flutter build windows --debug --no-pub `
  --dart-define=SKIP_DEV_PAGE=true `
  --dart-define=USE_BUNDLED_DEMO=true `
  '--dart-define=DEBUG_STARTUP_URL=http://127.0.0.1:18764/interpreter?mode=refresh-test'
Pop-Location
# 先关闭此构建的 Debug 实例；按当前架构选择 arm64 或 x64。
dart tool/test_windows_caption_refresh.dart C:/si/apps/desktop/build/windows/arm64/runner/Debug/simultaneous_interpreter.exe
```

`debug.clickRefresh` 原生入口和 VM 服务扩展仅在 Debug 构建提供。集成测试专用 URL 和演示资源开关通过构建参数传入，不改变应用默认启动配置。

2026-11-23 本机 Windows ARM64 Debug 验证：三个原生回归程序、四个 Dart 测试用例、真实 WebView 三次刷新及改动文件静态分析通过。实际窗口观察确认刷新按钮位于最小化左侧，系统三键显示完整。跨屏 DPI、Windows 10 和 x64 仍需在对应设备实测。

同日补充图标与最大化修复验证：ARM64 标题栏、激活和尺寸/还原原生回归通过。96 DPI 下最大化客户端顶部从屏幕 y=-8 修正为 y=0，刷新按钮范围为 y=0..23，与系统按钮可见部分垂直居中；普通窗口及还原后的对齐也经过断言和实际截图核对。可设置 `SI_CAPTION_SNAPSHOTS` 为已存在目录，再运行标题栏测试，导出普通、最大化和还原状态的 BMP 截图。
