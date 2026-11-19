# 内部 Web 页面点击导致应用焦点交替

## 根因与复现

Windows WebView 插件的纹理宿主调用 `CreateWindowEx(..., style=0, ..., flutterHwnd, ...)`。
缺少 `WS_CHILD` 时，`flutterHwnd` 指定的是 owner，创建出的宿主仍然是独立顶层窗口。
页面画面通过纹理显示在 Flutter 中，实际接收 WebView2 原生焦点的窗口却属于隐藏宿主。

实际链路：点击 Flutter 纹理 → 应用主窗口激活 → `SendMouseInput` 将输入交给
WebView2 → 浏览器子窗口获得焦点 → 隐藏宿主激活、应用主窗口失活。
后续点击重复这一链路，造成页面和窗口激活状态规律性交替。

`webview_host_focus_test.cpp` 创建真实 WebView2 composition controller，加载本地 HTML，
交替将焦点交回模拟 Flutter HWND 并发送鼠标按下/抬起；不调用 `MoveFocus`，不注入任何
应用 JS。旧样式下，`GetActiveWindow()` 和焦点窗口的 `GA_ROOT` 均变为隐藏宿主。
使用生产代码的新宿主工厂后，两者始终指向应用窗口。普通/置顶各 20 轮均通过。

Win32 语义参考：[CreateWindowExW](https://learn.microsoft.com/windows/win32/api/winuser/nf-winuser-createwindowexw)、
[Window Features](https://learn.microsoft.com/windows/win32/winmsg/window-features)。

## JS、置顶、小窗拖拽的关系

- 注入的 `windowDragScript` 不调用 `focus`/`blur`；监听 blur 只清除拖动起点。
  鼠标按下后移动至少 6 像素，且未命中交互控件/滚动容器，才调用拖窗桥接。
  脚本有重复注入保护。普通点击不会发起拖窗。
- Flutter 的全局拖窗监听跳过带 WebView metadata 的命中区域，避免与 DOM 拖窗重复触发。
- 原生拖窗确认左键仍按住，释放 capture 后向真实应用窗口投递标题栏拖动消息。
  隐藏顶层宿主会让浏览器输入和此应用窗口的激活目标不一致，因此拖窗可能放大症状。
- 置顶和窗口尺寸操作已使用 `SWP_NOACTIVATE`。普通窗口同样复现，说明置顶不是必要条件。
- 已有的 `WM_ACTIVATE/WA_INACTIVE` 防抢焦点修复继续保留：它解决切换到其他窗口时
  错误恢复 Flutter 焦点的问题，无法修正 WebView 自身错误的顶层层级。

## 修复

1. 生产工厂统一用 `WS_CHILD` 创建隐藏 WebView 宿主，浏览器和 Flutter 共享应用根窗口。
2. 子窗口定位转换到父窗口客户区坐标，并保留 sibling z-order；置顶由应用根窗口负责。
3. 应用移动、缩放或切换框架时通知 WebView2，即使宿主本地偏移没有变化。
4. 保持纹理渲染方式；没有增加焦点轮询、强制前台激活或 JS 抢焦点补丁。

## 自动化验证

```powershell
./tool/test_windows_webview_focus.ps1 -Workspace W:/pnuts_workspace/simultaneous_interpreter -DependencyWorkspace C:/si
./tool/test_windows_webview_position.ps1 -Workspace W:/pnuts_workspace/simultaneous_interpreter
./tool/test_windows_activation.ps1 -Workspace W:/pnuts_workspace/simultaneous_interpreter -FlutterEphemeralDirectory C:/si/apps/desktop/windows/flutter/ephemeral
./tool/test_windows_normal_restore.ps1 -Workspace W:/pnuts_workspace/simultaneous_interpreter
node tool/test_window_drag.cjs
```

2026-11-19，Windows ARM64：真实 WebView2 旧版/修复版各 40 轮输入对照通过；
24 组位置/缩放检查和 40 轮宿主焦点检查通过；40 次应用窗口切换通过；原生小窗/普通窗口
切换、标题栏拖拽命中及置顶回归通过；JS 拖拽阈值、控件排除、取消和重复注入回归通过。
完整 ARM64 Debug 应用构建成功；现有窗口模式冒烟测试通过（6 次模式切换、12 轮
viewport 恢复和多组尺寸变化）。Flutter 全局拖拽和 WebView 交互回归共 3 项通过。
x64 版本的真实 WebView2 对照测试也通过（Windows ARM64 主机上的 x64 仿真执行）。
ARM64 和 x64 的可分发 Debug 程序均构建成功，PE 架构、Web 清单及 Debug CRT 依赖检查通过。
这些测试不等同于对用户外部页面所有自定义 JS 或系统弹出菜单的鼠标端到端验证。

## 后续：页面元素首击没有切换焦点

窗口激活稳定后，进一步检查发现鼠标按钮事件不携带坐标：Dart 只发送 `button/isDown`，
原生端使用最近一次 hover/move 更新的 `lastCursorPos_`。首击前没有 hover、弹框改变
布局或原生焦点切换后，按钮事件可能仍命中旧坐标处的元素。窗口自身保持激活，页面却表现为
点击了新输入框后焦点没有转移。这是输入转发缺陷，前一轮只检查顶层激活的测试没有覆盖它。

另一个确认的缺陷是 Dart 的 50ms 焦点重试：首次点击请求 WebView 逻辑焦点后，定时器
还会再次检查并 requestFocus。若期间用户/弹框已经选择其他焦点，旧定时器会覆盖新选择。
回归测试先点击 WebView，再切换焦点并推进 60ms；保留重试时失败，移除重试后通过。

修复让按下、抬起和取消事件都携带各自的本地坐标，原生端在同一方法调用内更新 WebView2
鼠标位置，再发送按钮事件。DPI 缩放继续使用现有 `setCursorPos` 路径。没有增加页面
`element.focus()` 注入，也没有用第二次模拟点击补偿。
同时删除 50ms 延迟重试，仅在当前点击时请求一次 Flutter 逻辑焦点。

按用户建议进行 JS 对照：原生 WebView2 测试读取生产 `windowDragScript` 和
`suppressPageContextMenuScript`，分别完全不加载、加载这两段脚本；两种情况下都验证
输入框 A/B 单击切换、按钮首次点击打开模态框、模态框内输入框切换以及关闭后回到页面。
每次交互检查 DOM 焦点和恰好一次 click 事件，等待浏览器实际处理完成再断言。
两种脚本状态均通过，说明这些脚本在该测试页上没有吞掉正常坐标的首击。

新增 Flutter 回归直接发送没有 hover 前奏的鼠标 down/up 事件，验证每个按钮消息
携带自身坐标（包括抬起位置变化）。旧实现缺少坐标字段，修复后通过；相关 Flutter 测试
共 5 项通过，修改文件静态分析通过。x64 上的焦点重试测试也完成了修复前失败/修复后通过的对照。

保留 Debug 诊断开关 `--dart-define=DISABLE_WEBVIEW_INTERACTION_SCRIPTS=true`：
屏蔽宿主拖拽与右键脚本、关闭 Flutter 自定义右键菜单，保留页面 JS 和业务桥接。
默认关闭此诊断开关，以保留正常功能。此对照不能排除用户外部页面自身其他 JS 的影响。
