# interpreter_shortcuts

全局快捷键业务模块，包含两种明确区分的接入方式：

| 通路 | 配置来源与生命周期 | Windows 后端 | 回传 |
| --- | --- | --- | --- |
| Web 配置驱动（当前业务接入） | Web 下发完整配置，当前文档有效，不写原生文件 | WebShortcutHook / WH_KEYBOARD_LL；可表达的组合同时 RegisterHotKey 占位检查 | interpreterShortcut / action，无业务确认 |
| 持久化通用 API（兼容原有 SDK） | Dart 文件保存，应用生命周期 | hotkey_manager 0.3.0 | shortcut.fired / shortcut.complete |

新 Web 业务使用 interpreterSetShortcuts；下文原有持久化接口说明只适用于第二种通路。详细流程见 [Web 对接文档](../../docs/interpreter-b-shortcuts-web-flutter-analysis.md)。

- `ShortcutBinding`：规范化与组合键校验；业务 ID 不再限定 demo 前缀。
- `ShortcutCoordinator`：串行变更、配置冲突、revision/operationId、候选注册与回滚、启动恢复、节流、Web 就绪握手和业务完成确认。
- `ShortcutBackend` / `ShortcutStore`：可注入适配器；测试不注册真实系统热键。
- `HotkeyManagerBackend`：唯一系统注册后端；只有主 engine 创建。
- `FileShortcutStore`：用户目录 JSON、进程锁、多配置域、磁盘版本校验、备份恢复；Windows 宿主提供原子替换操作。
- `ShortcutBridgeModuleBindings`：注解生成的 shortcutBridge API；错误码稳定，提示从 Slang 的 `shortcuts` 文案读取。

宿主组合入口为 `NativeShortcutTransport`，每个窗口通过 `interpreter/shortcuts` 调用主 engine。runner 根据实际调用窗口补充配置域与 isMain，拒绝日志窗口；副窗口可以管理当前同域配置，但不能声明/激活主业务 action 或确认主页面执行。当前唯一触发目标为主业务 WebView。

宿主启动流程选择获准的内容后激活配置域：内置页面使用 builtin，在线页面使用 origin，目录页面使用解析后的绝对目录。切换配置域先释放旧键、关闭旧文档路由，再恢复新域；旧键清理失败则阻止切换。持久文件位于 LocalAppData/SimultaneousInterpreter/shortcuts.json，包含 schemaVersion、全局文件 revision 和各 profile 的独立 revision/bindings。未知高版本不覆盖；损坏主文件尝试有效 .bak；恢复后的第一次写入把损坏主文件保留为 .corrupt，不覆盖有效备份。

动作白名单由宿主通过 `allowedActions` 提供。当前应用开放 `web.toggleInterpretation`、`web.toggleSubtitle`；增加业务动作必须先由宿主批准，不能由网页任意声明获得原生权限。无 action、网页未加载或导航期间，不缓存/回放按键。后台失焦和隐藏不关闭路由、不显示窗口、不抢前台。

通用 Web SDK 位于 apps/desktop/assets/web/shortcuts.js，使用方式：

```javascript
const keyboard = await InterpreterShortcuts.attach({
  actions: {'web.toggleSubtitle': async params => subtitleService.toggle(params)},
  onStatus: event => console.log(event),
});
await keyboard.save({
  id: 'subtitle.toggle', scope: 'global', lifetime: 'application',
  target: 'business.main', key: {code: 'F10', modifiers: ['Control', 'Shift']},
  action: {kind: 'web', id: 'web.toggleSubtitle', params: null}, enabled: true,
});
```

只有设置页明确保存时调用 save；页面重新加载只调用 attach，自动使用已保存绑定。SDK 直接处理 Flutter 事件，不装 DOM 热键，不依赖焦点、定时器轮询或动画帧。完成确认超时不重复执行业务，SDK 也按 action 互斥。

Debug assets 的模拟与真实测试仍保留，真实模式现在复用本模块，不再包含另一套注册服务。早期 Debug 注册表配置与产品文件隔离，不隐式迁移或覆盖。

验证：`flutter test --no-pub`；全仓 `dart run tool/check.dart` 包含本模块。真实键盘、跨窗口与长时间后台仍需 Windows 实机回归，模拟事件不能替代验收。

## Web 配置驱动接口（2026-11-13）

通过 registerWebShortcutHandler 注册 raw handler；参数为一个对象：

```javascript
await window.flutter_inappwebview.callHandler('interpreterSetShortcuts', {
  enabled: true,
  bindings: [{action: 'any.web.action', modifiers: ['Alt'], keys: ['M']}],
}); // {success:true} 或 {success:false, errors:[{action,reason}]}
```

WebShortcutConfiguration 负责结构、动作/键重复及 Windows 虚拟键映射；WebShortcutCoordinator 负责串行整批替换、幂等、失效文档与配置代次过滤。action 来自 Web，不硬编码六个示例动作，不执行原生业务命令。原生仅向所属有效文档发送 receiveFlutter 的 {key:'interpreterShortcut',data:{action}}。

当前支持 Ctrl/Alt/Shift/Meta、字母数字、F1～F24 和已映射常用键/标点，单键或最多两键。F12、F5、Ctrl+R、Alt+Tab/Alt+F4、Win+L/Win+U 明确拒绝；其他系统占位失败返回 occupied。单键松开触发，双键完成触发，长按不重复，组合不会追加单键动作。两个普通键和纯修饰键使用全局观察，不能承诺排他占用，也不吞掉其他应用的普通键输入；无法在安全桌面监听。

App 仅主 engine 拥有这套后端；副窗口返回 forbidden。WebView 在 onLoadStart 发布独立的文档 sender，解决 Web 挂载下发早于 onLoadStop 的时序；刷新/错误/销毁同步撤销投递并排队释放原生句柄。enabled=false 释放本通路所有绑定；失败清空旧配置与部分新配置。原有通用 API 的文件配置不被覆盖。

键名以物理 Windows VK/OEM 映射为准，Plus 与 Equal 共用 OEM 键；不同键盘布局需实机验证。不支持的键或超过当前两键范围返回 unsupported_combination。每文档最多128项、action最长128字符，作为传输边界限制，不是业务动作数量限制。

验证：flutter test --no-pub；node tool/test_web_shortcut_demo.cjs；tool/web_shortcut_matcher_test.cpp 编译运行；Debug 实际链路见 docs/shortcut-demo.md。
