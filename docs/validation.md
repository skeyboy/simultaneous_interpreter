# 验证记录

日期：2026-11-09。Windows 11 ARM64；Flutter 3.47.8 / Dart 3.13.7；本地运行目录 C:\si。

| 检查 | 结果 |
| --- | --- |
| 静态分析 | 无问题 |
| 协议与命名注册表测试 | 10 项通过：命名隔离、同名方法、回调、校验、动态注册、解绑、超时、错误与关闭 |
| 本地 HTTP 静态服务测试 | 3 项通过 |
| 业务桥接测试 | 2 项通过：方法组隔离、窗口参数、空数据和错误参数无副作用 |
| 日志核心与查看页测试 | 3 项通过：有界写队列、序列化快照、顺序/失败隔离、增量读取、搜索及清空显示 |
| 开发页 widget 测试 | 2 项通过 |
| JS SDK 模拟及语法检查 | 通过；含不同 handler 的返回和事件隔离 |
| Windows ARM64 Debug 构建 | 通过，已恢复普通开发启动模式 |
| Windows ARM64 Release 构建 | 通过 |
| Windows 真实多 handler | 通过；默认、windowBridge、logBridge、echoBridge 及动态 smokeRuntime |
| Flutter → JS / JS → Flutter / 事件 | 两个业务窗口各自报告 passed=true，端点隔离检查通过 |
| 跨窗口日志及单例查看窗口 | 通过；真实 windowId、中文 JSON 日志历史、重复打开同一 HWND |
| 三窗口主窗口关闭/托盘唤回 | 通过；副窗口与日志窗口显示、位置、置顶保持不变 |
| 最终显式退出 | 退出码 0 |

统一检查：dart run tool/check.dart。共 20 项 Dart/widget 测试。

完整原生回归命令：
```powershell
cd apps/desktop
flutter build windows --debug --dart-define=WINDOW_SMOKE_TEST=true --dart-define=LOG_SMOKE_TEST=true
cd ../..
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tool/test_windows_tray.ps1 -MinimumWindows 3 -ExpectedBridgeWindows 2 -VerifyWindowBridge -VerifyLogWindow -VerifyHandlers
```

最新报告：本地 apps/desktop/build/tray-smoke-b5889b2259d64eb292629e9a20070e61.json。windowsBefore=3、mainHiddenOtherWindowsUnchanged=true、trayIconPresent=true、sameWindowsRestored=true。stdout 同时包含两个 WINDOW_SMOKE_TEST、两个 HANDLER_SMOKE_TEST、LOG_SMOKE_TEST_MAIN 和 LOG_SMOKE_TEST_VIEWER 成功报告；异常输出独立保存为 .err.log。

动态注册测试在真实控制器上添加/移除 addJavaScriptHandler，未重载 HTML。事件测试分别发送到 logBridge 和 windowBridge，默认端点事件计数保持 0。

托盘检查使用真实 HWND、Shell_NotifyIconGetRect 与系统关闭/通知消息，未模拟鼠标实际点击通知区域。右键菜单、Explorer 重启、系统关机和跨机器安装尚需人工验收。

当前保留 Windows WebView 插件本地生命周期补丁和原始许可证。第三方 CMake CMP0175 为非阻塞开发者警告。日志仅驻留本次进程内，测试 stdout/stderr 文件属于验证产物，不代表启用了业务日志磁盘持久化。

参见 architecture.md、bridge.md、logging.md、windows.md、web-server.md。

