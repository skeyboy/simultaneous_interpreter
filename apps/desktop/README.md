# desktop 宿主

此目录是 Windows Flutter 应用入口，依赖 workspace 根目录的 packages 和 lockfile。请从仓库根目录安装依赖、生成和检查，再从此目录启动：

```powershell
# workspace 根目录
flutter pub get
dart run tool/generate.dart
dart run tool/check.dart
cd apps/desktop
flutter run -d windows
```

Windows 共享盘请使用根目录的 tool/prepare_windows_debug.ps1 和 windows-local.code-workspace，勿直接在 Y: 或 UNC 路径创建插件链接。

- lib/main.dart → src/bootstrap.dart：初始化及依赖组合。
- lib/di.dart：宿主服务注册；修改后重新生成 di.config.dart。
- lib/router.dart：宿主路由；修改后重新生成 router.gr.dart。
- lib/src/platform/windows：core 契约的 Windows 实现。
- windows/runner/window_channel.cpp：原生窗口通道；flutter_window.cpp：engine 与窗口生命周期。
- assets/web：随包可信页面、桥接 SDK 和 demo。

完整说明：[架构](../../docs/architecture.md) · [桥接](../../docs/bridge.md) · [窗口](../../docs/windows.md) · [验证](../../docs/validation.md)。
