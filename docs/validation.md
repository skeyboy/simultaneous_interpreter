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

## 组件化优化复核（2026-11-09）

源码位于共享盘，Windows 构建使用独立目录 C:\si-opt-1109；未覆盖原 C:\si 调试工作目录。SDK 为 Flutter 3.47.8 / Dart 3.13.7。

| 检查 | 结果 |
| --- | --- |
| dart run tool/check.dart | 通过，静态分析无问题 |
| Dart / Widget | 32 项通过：协议 13、HTTP 5、业务 2、日志 6、宿主及会话 6 |
| JS 模拟与三个脚本语法检查 | 全部通过 |
| WebBridgeSessions | 导航结束 pending、旧发送失效、端点隔离、快照不可变 |
| LogBuffer | 容量、快照、重复序号、搜索、级别及清空后游标保留 |
| Windows ARM64 Debug | 重构后构建通过 |
| Windows ARM64 Release | 重构后构建通过，未启用 smoke 编译参数 |
| 重构后三窗口回归 | 通过，进程退出码 0 |

重构后报告：C:\si-opt-1109\apps\desktop\build\tray-smoke-807c3fb36b8c402aa389d318880fa169.json。windowsBefore=3，mainHiddenOtherWindowsUnchanged、trayIconPresent、sameWindowsRestored 和 passed 均为 true。两个业务窗口的创建参数、双向调用、动态 handler 与事件隔离全部通过；跨窗口日志和单例查看窗口通过。

初期回归曾出现额外窗口导致状态断言失败，以及一次状态断言通过但退出超过 30 秒。后续完整回归通过；保留失败报告和日志以便跟踪，不能把单次成功解释为此前退出超时已被证明根治。验收脚本仍保持 30 秒限制，超时会输出原生报告和诊断路径，所有 *_SMOKE_TEST_FAILED 都会纳入失败判断。

本轮未测量 CPU/内存性能指标，改进结论限于减少空轮询重建、缓存搜索文本和更明确的组件边界。跨机器安装、实际托盘菜单和 Explorer 重启仍需人工验收。

