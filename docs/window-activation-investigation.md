# 置顶窗口在切换窗口时闪烁

## 根因

`apps/desktop/windows/runner/win32_window.cpp` 的 `WM_ACTIVATE` 分支原先无条件执行 `SetFocus(child_content_)`。
`WM_ACTIVATE` 同时通知激活和失活，`LOWORD(wparam) == WA_INACTIVE` 表示当前窗口正在失活。
此时给自己的 Flutter 子窗口设置焦点，会重新激活它所属的顶层窗口，与用户正在激活的窗口争抢焦点。
标题栏激活状态和窗口前后顺序的反复变化表现为闪烁、抖动；置顶时尤其明显。

置顶桥接调用已经使用 `SWP_NOACTIVATE`，问题不在重复设置置顶或窗口尺寸。
修复在公共 Win32 宿主层完成，主窗口、副窗口和悬浮模式共享这一处理。

## 修复

仅在 `LOWORD(wparam) != WA_INACTIVE` 且 Flutter 子窗口存在时恢复子窗口焦点。
保留 `WA_ACTIVE` / `WA_CLICKACTIVE` 的原有焦点行为，失活时不调用 `SetFocus`。
置顶属性继续由 `HWND_TOPMOST` 管理，无需靠抢占输入焦点维持。

## 回归验证

`window_activation_test.cpp` 直接编译生产代码 `win32_window.cpp`，创建两个真实 Win32 宿主，
用原生 EDIT 子窗口作为焦点目标，不启动 Flutter engine。Flutter 运行库仅用于宿主创建时的 DPI 查询。

```powershell
./tool/test_windows_activation.ps1 -Workspace C:\si
```

默认读取工作区 `apps/desktop/windows/flutter/ephemeral` 中已生成的 Flutter 头文件和运行库。
源码位于共享盘时，可以用 `-FlutterEphemeralDirectory` 指向相同架构的本地运行库目录。

验证内容：

- 普通和置顶状态下，普通失活及带最小化标记的失活消息都不能抢回另一个窗口的焦点。
- 在两个真实窗口之间进行共 40 次激活切换，激活窗口的子控件收到焦点，激活/失活消息数量稳定，不反复激活。
- 窗口坐标、尺寸和置顶属性不随激活切换变化。

2026-11-11，Windows ARM64：原代码在 `GetFocus() == other.content` 断言处失败；
应用修复后同一测试通过。该测试覆盖公共原生窗口处理，不等同于完整 Flutter/WebView 应用的鼠标端到端测试。
