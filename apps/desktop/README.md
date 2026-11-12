# desktop 宿主

Windows x64 / ARM64 的 exe 安装器与便携包入口为仓库根目录 `tool/package_windows.ps1`，用法及依赖见[打包说明](../../README.md#windows-exe-打包intelamd-x64-与-arm64)。

此目录是 Windows Flutter 应用入口，依赖 workspace 根目录的 packages 和 lockfile。请从仓库根目录安装依赖、生成和检查，再从此目录启动：

```powershell
# workspace 根目录
flutter pub get
dart run tool/generate.dart
dart run tool/check.dart
cd apps/desktop
flutter run -d windows
```

Windows 共享盘（X: / Y: / UNC）不能直接创建 Flutter 插件链接。从仓库根目录执行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tool\run_windows.ps1` 可同步并在 C:\si 启动。VSCode 调试请打开 windows-local.code-workspace，再选择“译员同传 Windows（本地调试）”，避免当前文件 Run/Debug 又从共享目录运行。已有本地修改应先回写或备份。

- lib/main.dart → src/bootstrap.dart：初始化及依赖组合。
- lib/di.dart：宿主服务注册；修改后重新生成 di.config.dart。
- lib/router.dart：宿主路由；修改后重新生成 router.gr.dart。
- lib/src/platform/windows：core 契约的 Windows 实现。
- windows/runner/window_channel.cpp：原生窗口通道；flutter_window.cpp：engine 与窗口生命周期。
- assets/web：随包可信页面、桥接 SDK 和 demo。

完整说明：[架构](../../docs/architecture.md) · [桥接](../../docs/bridge.md) · [窗口](../../docs/windows.md) · [验证](../../docs/validation.md)。
