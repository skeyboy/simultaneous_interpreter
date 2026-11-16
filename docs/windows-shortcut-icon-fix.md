# 安装后快捷方式仍显示旧图标：根因与修复

2026-11-13 本机排查结果：

- 桌面“译员同传”快捷方式指向当前安装目录的 `bin/arm64/simultaneous_interpreter.exe`，目标正确。
- 已安装 exe、本地 ARM64 Release、本地 x64 Release 的主图标资源均含 9 帧，逐帧数据与当前 `app_icon.ico` 一致，已排除漏构建和旧包内容。
- 旧快捷方式的 `IconLocation` 为 `,0`，由 Windows 使用 exe 的默认图标；快捷方式名称和 exe 路径未随升级变化，Explorer 继续显示之前缓存的图标。

## 修复

`tool/windows/installer.iss` 在编译时计算主图标的 SHA-256，将独立 ICO 安装为 `icons/pnuts-mic-<SHA256>.ico`。桌面、开始菜单快捷方式通过 `IconFilename` 显式引用该文件，卸载入口亦使用该图标。图标内容发生变化时，路径随之改变，即使应用版本及 exe 路径不变，也不会继续使用原图标路径的缓存。

单架构及 universal 安装分支共用这套规则；架构选择和快捷方式 exe 目标保持原样。安装器自身的图标也来自同一个源文件。

`tool/repair_windows_shortcut_icon.ps1` 可修复已经安装的本机快捷方式：复制当前 ICO 到安装目录，仅修改启动目标属于该安装目录的桌面和开始菜单快捷方式，保留原启动参数，备份原 `.lnk` 到 `build/shortcut-icon-backup/`，并通过 `SHChangeNotify` 通知 Shell 更新。无需删除全局图标缓存或重启 Explorer。

## 验证

- x64、ARM64、universal 三种安装器编译通过。
- 使用真实安装脚本、隔离的 AppId/应用目录/快捷方式名称，执行 ARM64 与 universal 的安装及同版本覆盖升级测试。两次安装使用不同 ICO，验证安装后的 ICO 内容、桌面与开始菜单快捷方式图标路径、启动 exe 路径，以及图标哈希变化后路径确实改变；测试结束卸载隔离应用。
- 本机现有桌面及开始菜单快捷方式已修复；Windows `SHGetFileInfo` 返回的桌面快捷方式图标已确认为新版麦控精灵。业务应用进程保持运行。
- universal 安装器使用此前已验证包含新版图标的 x64/ARM64 payload 重新编译，保留原启动地址；更新 `dist/windows` 安装包及 SHA-256。旧安装器备份在 `build/icon-diagnosis/`。

安装升级回归脚本为 `tool/test_windows_installer_icon.ps1`。需提供真实的 `SourceDir`、`WebViewBootstrapper` 和 `IsccPath`；测试 universal 时另提供两种架构的 `X64SourceDir`、`Arm64SourceDir`。测试机应已有 WebView2 Runtime；测试不会启动业务应用。

参考：[Inno Setup IconFilename](https://jrsoftware.org/ishelp/topic_iconssection.htm)、[编译期 GetSHA256OfFile](https://jrsoftware.org/is6help/topic_getsha256offile.htm)。
