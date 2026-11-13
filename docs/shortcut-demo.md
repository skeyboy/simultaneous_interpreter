# Debug assets 快捷键测试

日期：2026-11-12。仅 Windows Debug 内置 assets demo 开启；Release/Profile 隐藏测试区；生产 shortcutBridge 仍由独立模块提供。完整产品方案仍见[快捷键综合方案](shortcuts.md)，本实现是独立的 Debug 验证入口。

## 入口与模式

运行 Debug 应用，在开发启动页保持 HTML 目录与在线 URL 为空，点击“进入应用”。页面顶部新增“快捷键设置 · Debug”。支持中英文，其他界面的新增文案暂回退英文。

- **模拟模式**默认开启，不注册任何系统热键，不改真实配置。可操作保存、更新、冲突检查、启停、删除、故障注入、模拟触发与内存快照恢复。刷新页面清空模拟状态。
- **真实模式**的执行握手仅允许主窗口；生产 API 已由独立模块提供；自动连接 ready/activate，但不自动保存默认键。副窗口可做模拟测试，真实模式保持不可用，避免多个 engine 争抢热键。在线页、自定义目录不安装真实接口。

两种模式的动作仅切换演示同传/字幕的布尔状态并增加计数，不启动 ASR、翻译或录音。真实模式中的系统按键由 hotkey_manager 0.3.0 注册，Flutter 通过 receiveFlutter 投递，Web 回 shortcut.complete。切换到模拟模式不会停用已保存的真实绑定。

## 设置与冲突

1. 选择测试动作、功能键和 Ctrl/Alt/Shift；或点击“开始录制”，再在录制框按键。至少包含 Ctrl 或 Alt，不支持 F12、Win/Meta 和纯修饰键。录制期间短暂停止 demo 业务投递，取消/失焦恢复；15 秒兜底恢复。
2. 点击“检查冲突”查看规范化组合键、已有动作及状态。预检查不向 OS 试注册，系统占用仅在正式保存时确认。
3. 点击“保存 / 更新所选动作”。同动作修改使用 update；不同动作的同键配置返回 SHORTCUT_CONFLICT，系统注册失败返回 HOTKEY_UNAVAILABLE，保存失败返回 PERSISTENCE_FAILED。失败保留输入和旧配置。
4. 停用的绑定仍保留配置占位；删除或改键后，其他动作才能使用该组合键。修改前读取 revision，防止并发窗口覆盖；operationId 重试幂等。
5. 下方“绑定与原生执行历史”显示 registrationState、deliveryState、cleanupPending 及最近 50 条历史。“Web 动作计数与事件”区分 simulated/native，记录事件当时的焦点、可见性与执行结果。

真实配置保存到当前用户 `HKCU\Software\SimultaneousInterpreter\Debug\Shortcuts` 的 Settings 值（UTF-8 JSON），与未来产品配置隔离。单个注册表值替换保存配置，当前用户 LocalAppData 下的文件锁限制一个 Debug 进程持有注册服务。读取/版本错误会阻止覆盖原记录；应用退出释放系统注册与锁，下次进入内置 demo 恢复 enabled 的绑定，不需要再次点击保存。

## 模拟测试集

点击“运行隔离模拟测试集”，使用新建的独立模拟实例，不更改当前模拟设置和真实绑定。测试结果逐项展示 passed：

| 场景 | 预期 |
| --- | --- |
| 新建绑定 | 配置 revision 增加 |
| 同组合键绑定其他动作，修饰键顺序不同 | 规范化后识别冲突 |
| 注入系统占用，更新组合键 | 更新失败，旧键保留 |
| 注入配置保存失败 | 配置快照与 revision 不变 |
| 过期 revision | 拒绝写入 |
| 停用后同键绑定其他动作 | 仍提示配置占位 |
| 模拟服务重启 | 恢复已保存的停用状态 |
| F12 保留键 | 返回 UNSUPPORTED_KEY |
| 删除绑定 | 移除配置 |

手动故障注入只影响当前模拟实例的下一次通过校验的写操作；不具备修改真实 OS 占用或真实存储故障的能力。

## 真实键盘验收

保存一个可用组合键（默认 Ctrl+Shift+F9 仍可能被其他应用占用），依次验证：

| 场景 | 观察点 |
| --- | --- |
| WebView 获得焦点 | native 计数增加，历史有 fired/complete=succeeded |
| 点击 Flutter 工具栏后按键 | 不依赖 DOM keydown，仍执行业务 |
| 其他应用处于前台 | Web 事件记录 focused=false，目标应用不抢前台 |
| 主窗口最小化、关闭到托盘 | 主 engine/WebView 保持运行，完成确认不依赖恢复窗口 |
| 后台 1、5、30 分钟 | 按键后读结果，确认实际完成而非只有 fired；异常过期/unknown 不补执行 |
| 刷新页面 | 新代次完成握手，原注册继续有效，旧代次消息不可执行 |
| 完全退出再启动内置 demo | 从 Dart 原生存储恢复，不再次 bind |
| 停用、删除 | 相应组合键停止执行业务；其他绑定正常 |
| 系统占用、设置错误 | 展示失败，旧配置保留，不伪报成功 |

按住键采用 300ms 节流和待确认互斥，不承诺严格一次。系统按键有效期 2 秒、完成确认默认 5 秒。业务 WebView 不因 blur/visibilitychange 卸载监听，不调用 pause/TrySuspend；异常页面销毁/导航期间不回放按键。测试结束明确停用或删除真实 demo 绑定，避免下次启动继续占用组合键。

## 自动验证

`node tool/test_shortcut_demo.cjs` 覆盖 Debug 开关、隔离模拟集、真实协议握手、失焦/隐藏文档执行、过期/重复/旧代次拒绝和原生后端缺失。`modules/shortcuts/test/shortcut_coordinator_test.dart` 覆盖 Dart 注册与存储失败回滚、占位冲突、并发版本、重启恢复、投递与确认。两者已加入 `dart run tool/check.dart`。

自动测试中的后台文档和后端是可控替身，不能替代上表 Windows 真实键盘验收。x64 构建与长时间后台场景需分别验证。

2026-11-13：真实后端已迁入 modules/shortcuts，配置保存位置改为当前用户 LocalAppData/SimultaneousInterpreter/shortcuts.json。上述 Debug 注册表位置仅描述旧版数据，不自动迁入产品配置。Release 的快捷键 API 可供获准页面使用，Debug 测试 UI 仍仅在 Debug 展示。

## Web 配置驱动 Demo（2026-11-13）

Debug 内置页面顶部新增“Web 配置驱动快捷键”测试区。启动自动下发配置，初始 enabled=false，示例键 F20。可以编辑完整 JSON 的 action/modifiers/keys 和 enabled，再点击“应用配置”。配置保存在 Web localStorage 的 web-shortcut-demo:v1；App 不额外持久化。新配置完整替换旧绑定；输入期间暂停，离开输入恢复，关闭页面主动停用。

事件区显示 App 原样回传的 action、焦点与可见性，支持任意 Web 动作标识。本区使用真实 interpreterSetShortcuts 接口，与下方旧持久化 API 测试区分别展示。两区同时占同组合键会返回占用失败，避免重复触发。

自动检查：node tool/test_web_shortcut_demo.cjs（已加入 tool/check.dart）；modules/shortcuts/test/web_shortcut_coordinator_test.dart；tool/web_shortcut_matcher_test.cpp。

实际 Windows 自动闭环：在本地构建目录执行 flutter build windows --debug --no-pub --dart-define=SKIP_DEV_PAGE=true --dart-define=WEB_SHORTCUT_SMOKE_TEST=true --dart-define=WEB_SHORTCUT_SMOKE_REPORT=C:/绝对路径/report.json，然后启动生成的 exe。测试通过真实 WebView/JS raw 调用注册，再通过 Debug 专用 SendInput 发 F20～F24 范围测试键，检查回传、长按去重、修改后旧键失效、暂停、双普通键和失败清理，输出 JSON 后退出。webShortcutSmoke 仅在 Debug 且显式测试编译标志下注册；Release 无该 JS 入口，原生注入接口也仅 Debug 编译。

上述测试构建只用于自动验证。日常手动 Demo 使用不带 WEB_SHORTCUT_SMOKE_TEST 的 Debug 构建；生产构建不展示测试 UI。

自动化也可运行 tool/windows/test_web_shortcuts.ps1 -WorkspaceRoot C:/本地工作区。脚本构建显式测试版、启动 Demo、检查新生成 JSON 的 passed 状态并在失败时返回错误；-SkipBuild 可复用相同测试标志的已有构建。测试结束释放原生绑定，并恢复进入测试前的 Demo localStorage 配置。原生按键链路是真实 SendInput；输入焦点为脚本分发 DOM 事件，不替代人工点击验收。实际结果见 [验证记录](validation.md)。
