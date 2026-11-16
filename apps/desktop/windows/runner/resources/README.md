# Windows 图标

当前采用 **Pnuts 麦控精灵** 设计：微笑麦克风、双滑杆控制按钮、紫色花瓣与星光。

- `app_icon.svg` / `app_icon.ico`：应用主图标。ICO 包含 16/20/24/32/40/48/64/128/256 px。
- `tray_icon.svg` / `tray_icon.ico`：透明背景的托盘简化版。ICO 包含 16/20/24/32/48/64 px。

`Runner.rc` 通过 `IDI_APP_ICON`（101）和 `IDI_TRAY_ICON`（102）将图标嵌入 exe。应用图标保持最低资源编号，供窗口与任务栏使用。托盘按系统小图标尺寸加载专用资源。安装器的 `SetupIconFile` 同样引用 `app_icon.ico`。

安装器另将主图标安装为 `icons/pnuts-mic-<SHA256>.ico`，桌面、开始菜单快捷方式及卸载入口显式引用该文件。图标内容变动即改变路径，即使应用版本未变也能避开原 exe 路径的旧图标缓存。快捷方式启动目标仍为对应架构的 exe。

图标是 Windows 原生编译资源，修改后需停止应用并重新构建；Flutter 热重载不会更新 exe 图标。已有安装包需重新打包才会采用新图标。

设计源方案及对照图位于项目根目录 `output/branding/mic-control/`；前版 `output/branding/pnuts-sprite.*` 保留。
