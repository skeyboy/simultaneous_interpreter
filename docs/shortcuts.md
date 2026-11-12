# 键盘快捷键架构与交互方案

状态：设计方案，基于当前命名 handler、独立窗口、托盘和日志架构；本轮不宣称 shortcutBridge、快捷键 SDK 或系统热键已经实现。接口与示例均为拟定契约。

已实现的固定快捷键：Windows 页面普通刷新 F5 / Ctrl+R。WebView 原生焦点沿用浏览器行为，Flutter 焦点及加载错误遮罩由 AssetWebView 兜底；这不依赖本文拟定的 shortcutBridge。范围与验收限制见 [在线页面权限与刷新](web-permissions-and-refresh.md)。

## 设计结论

新增 shortcutBridge，承载快捷键配置和触发请求。快捷键定义由 Dart 统一管理，输入端缓存当前生效的匹配表；按键是否消费必须在输入回调内同步决定，业务执行再走现有异步桥接。

把“按什么键”“在哪生效”“执行什么动作”分开：

- ShortcutBinding：组合键、作用域、绑定 ID、动作 ID 与 JSON 参数。
- ShortcutCoordinator：规范化、冲突检查、所有权、版本、启停和执行调度。
- ShortcutCommandRegistry：注册可执行动作，复用现有窗口/日志服务，不接受任意原生方法名。
- 输入适配器：Web DOM、Flutter Shortcuts/Actions；需要原生拦截时再增加 WebView2 accelerator 和系统 global hotkey。
- shortcutBridge：注册方法和回传结果，复用 BridgeRegistry/BridgeDispatcher，不在 WebView 组件中写业务。

```mermaid
flowchart TD
  Editor[开发页 / JS 快捷键设置] --> RPC[shortcutBridge]
  RPC --> Coordinator[Dart ShortcutCoordinator]
  Coordinator --> Rules[生效绑定与 revision]
  Rules --> DOM[JS DOM 匹配缓存]
  Rules --> Flutter[Flutter 焦点适配器]
  Rules --> Native[可选 WebView2 / Win32 适配器]
  DOM --> Trigger[统一触发与去重]
  Flutter --> Trigger
  Native --> Trigger
  Trigger --> Commands[动作注册表]
  Commands --> Services[窗口 / 日志 / 会话服务]
  Commands --> JS[当前文档的 shortcut.execute 回调]
  Coordinator --> Logs[AppLogger / 独立日志窗口]
```

## 作用域与窗口独立性

| scope | 生效范围 | 主窗口隐藏后 | 所有者 |
| --- | --- | --- | --- |
| web | 当前文档有焦点时 | 不触发 | 当前文档会话 |
| window | 当前业务窗口处于前台，焦点在 Flutter 或 WebView | 该窗口隐藏后不触发；其他窗口不变 | 当前窗口/文档 |
| global | 系统级热键，应用后台也可触发 | 继续有效 | 原生进程级服务 |

第一阶段实现 web/window；global 为第二阶段能力，未实现的 scope 必须返回 UNSUPPORTED_SCOPE，不能注册成功后静默失效。

同一组合键允许分别绑定在两个独立窗口中，仅前台窗口执行自己的动作。主窗口关闭到托盘不能注销副窗口的绑定，也不能把触发目标改成主窗口。日志窗口拥有自己的窗口作用域；全局“唤回主窗口”只恢复主窗口，不联动副窗口。

global 的注册与 WM_HOTKEY 接收放到现有 InterpreterTrayHost 或其拥有的 HotkeyManager，不能挂在某个易销毁的业务窗口上。跨 engine 状态由原生进程服务协调，不能用各 isolate 中的 get_it/静态 Map 冒充进程共享注册表。

## 模块与项目落点

```text
modules/shortcuts/                         # 拟新增
  lib/shortcuts.dart                       # 纯 Dart 定义/匹配/冲突模型
  lib/interpreter_shortcuts.dart           # 额外导出 Flutter 焦点适配器
  lib/src/domain/shortcut_binding.dart
  lib/src/domain/shortcut_key.dart
  lib/src/application/shortcut_coordinator.dart
  lib/src/application/shortcut_command_registry.dart
  lib/src/presentation/flutter_shortcut_scope.dart
modules/core/lib/src/shortcut_platform.dart # 仅系统热键能力契约
modules/interpretation/lib/src/application/shortcut_bridge.dart
apps/desktop/lib/src/platform/windows/native_shortcut_platform.dart
apps/desktop/lib/src/dev/shortcut_settings_page.dart
apps/desktop/windows/runner/hotkey_manager.cpp/.h
apps/desktop/assets/web/shortcuts.js
```

匹配/校验/动作注册是纯 Dart，Flutter Focus 只是适配器。业务方法安装使用 registerShortcutHandlers，createWorkspaceRegistry 中注册独立 shortcutBridge。日志模块只接收结果，不参与按键路由。现有窗口服务只增加必要的 restoreMain 能力，快捷键不自行销毁 HWND 或修改其他窗口。

## 绑定模型

```json
{
  "id":"window.logs",
  "label":"查看日志",
  "scope":"window",
  "lifetime":"document",
  "key":{"code":"KeyL","modifiers":["Control","Shift"]},
  "action":{"kind":"command","id":"app.openLogs","params":null},
  "enabled":true,
  "consume":true,
  "allowInEditable":false,
  "repeat":false
}
```

- code 使用物理键标识；JS 对应 KeyboardEvent.code，Flutter 对应 PhysicalKeyboardKey。展示字符串如 Ctrl+Shift+L 只用于 UI，不作为解析后的唯一真值。
- 修饰键规范顺序 Control、Alt、Shift；区分多余修饰键，忽略左右侧和 CapsLock/NumLock。初期只支持单次组合键，不做多段序列。
- 第一阶段不开放 Windows/Meta 组合键、纯修饰键、无修饰字母及浏览器/系统保留组合；具体保留表由平台适配器校验。
- global 初期限制为 Control/Alt 参与的功能键组合，排除 F12；使用功能键避免把物理字母 code 与 RegisterHotKey 的布局相关虚拟键错误等同。其他布局映射通过 capabilities 扩展，不静默转换。
- params 可为复杂 JSON 或 null；省略视为 null。绑定本身不能为空。
- document 为 JS 默认且允许的生命周期；window/application 由宿主配置授予。所有者 windowId、documentGeneration、ownerToken 由框架推导，客户端不能指定别人的窗口。

机器可读的拟定模型见 shortcut-binding.schema.json；示例见 examples/shortcut-bindings.json。Schema 只验证结构，平台支持、冲突和所有权还需 Coordinator 校验。

## 动作模型

command 对应 Flutter/宿主动作注册表，如 app.openLogs、window.toggleAlwaysOnTop。注册表显式绑定已有服务，执行目标为当前窗口；不开放任意 MethodChannel 方法或任意脚本字符串。

web 对应当前文档注册的动作，如 web.toggleSubtitle。拟定 JS SDK 提供 registerAction(actionId, callback)，维护动作表；Flutter 统一调用 shortcutBridge 下的固定方法 shortcut.execute，携带 actionId、bindingId、invocationId、revision 和 params，JS 再分发到已注册动作。

这样不必为每个快捷键新增 addJavaScriptHandler，也不会把用户配置里的 method 当作任意原生权限。绑定时探测/确认 web 动作存在；导航后旧动作表失效。

初期 global 仅允许 application 生命周期的 app.restoreMain，由宿主直接执行；不依赖后台 JS 是否就绪，不排队执行旧文档回调。

## 拟定桥接 API

| method | params | 结果 |
| --- | --- | --- |
| shortcut.capabilities | null | 支持的 scope/code/backend/保留键与配置版本 |
| shortcut.list | null | 当前调用者可见的 bindings 和 revision |
| shortcut.bind | binding + expectedRevision | 生效 binding、规范化组合键、revision |
| shortcut.update | id + changes + expectedRevision | 更新后的 binding 和 revision |
| shortcut.unbind | id + expectedRevision | removed、revision |
| shortcut.setEnabled | id + enabled + expectedRevision | 当前状态与 revision |
| shortcut.trigger | bindingId + revision + invocationId + 输入上下文 | accepted / skipped / action result |

这些方法均复用现有 v1 信封，handlerName=shortcutBridge。list/capabilities 支持 null 参数；修改操作必须提供必需字段。trigger 不接受客户端传入新的 action、目标窗口或脚本内容，而是重新查服务端保存的绑定。

跨端通知使用当前命名会话：shortcut.changed、shortcut.fired、shortcut.failed。changed 仅作 UI 通知，不能当作唯一配置同步渠道，因为现有事件不重放且不保证接收。

拟定使用方式（尚非当前可调用 API）：
```javascript
const client = interpreter.createClient('shortcutBridge');
const keyboard = await InterpreterShortcuts.attach(client);
const offAction = keyboard.registerAction('web.toggleSubtitle', async params => {
  return {visible: true, params};
});
await keyboard.bind({
  id: 'subtitle.toggle', scope: 'web', lifetime: 'document',
  key: {code: 'KeyY', modifiers: ['Control', 'Shift']},
  action: {kind: 'web', id: 'web.toggleSubtitle', params: {items: [null, 1]}}
});
// 组件销毁：解绑所拥有的 binding，调用 offAction、keyboard.dispose。
```

## 注册与变更流程

```mermaid
sequenceDiagram
  participant UI as JS/Flutter 设置页
  participant C as Coordinator
  participant B as 输入后端
  UI->>C: bind(binding, expectedRevision)
  C->>C: 校验名称/所有权/动作/保留键/冲突
  C->>B: 准备候选匹配表或 OS 注册
  B-->>C: 应用状态或明确错误
  C->>C: 提交 revision 与绑定
  C-->>UI: binding + revision + backend 状态
  UI->>UI: SDK 原子切换本地缓存，再 resolve bind
  C-->>UI: changed 通知（辅助）
```

Dart 是配置真值，JS 只缓存匹配所需数据。Shortcut SDK 在 attach 时先注册固定的安装/执行方法，再 list 拉取完整快照；绑定结果中的 revision 与本地缓存确认完成后，bind Promise 才视为成功。

运行中由 Flutter 设置页修改时，Coordinator 通过 receiveFlutter 的 key/data 消息通知 JS 安装配置；JS 完成后需通过 shortcutBridge 的 addJavaScriptHandler 回调主动确认，不能把脚本执行成功视为安装完成。桥接断开时保留宿主绑定配置，但把该文档后端标记 unavailable；重连重新拉取快照，不重放旧按键。

相同 owner/id 的重试在定义相同时幂等；不同定义须显式 update。revision 不符返回 REVISION_CONFLICT 并要求重新 list，防止多个设置入口互相覆盖。组合键冲突返回已有绑定 ID 和作用域，不静默抢占。

原生热键注册失败不得报告成功。更新 global 组合键时应先尝试新注册再交换，并清理旧注册；跨 OS 注册和 JS 缓存无法形成真正分布式事务，失败需返回实际 applied/rollback 状态并重新同步，而不是宣称绝对原子。

## 按键触发流程与防重复

### WebView 焦点

1. shortcuts.js 在 document 捕获阶段监听 keydown，并维护 focusin/focusout、compositionstart/compositionend 状态。
2. 同步检查事件是否属于当前焦点文档、是否 composing、是否 editable、是否 repeat，并在本地生效缓存匹配组合键。
3. 只有匹配且允许消费时，立即 preventDefault；必要时按明确策略停止传播。不能先 await shortcut.trigger 再 preventDefault。
4. 生成 invocationId，异步提交 bindingId/revision/触发上下文；Coordinator 校验 owner 和当前有效状态，然后执行 command 或调用当前文档的 shortcut.execute。
5. 执行结果用于 UI/日志，不追溯改变已发生的按键消费。触发失败不自动重复执行。

editable 检查使用 composedPath，覆盖 input、textarea、contenteditable 及 Shadow DOM 编辑器。默认不拦截输入框中的复制/粘贴等编辑行为；IME 组合输入期间不执行窗口/网页快捷键。AltGraph 默认不按 Control+Alt 快捷键处理。

### Flutter 焦点

FlutterShortcutsAdapter 使用 Shortcuts/Actions 与 Focus 状态，消费同一版本绑定模型。焦点在原生 WebView 时不假定按键会继续传到 Flutter；此时交由 Web DOM 适配器。开发页、日志页等纯 Flutter 窗口使用自己的窗口适配器。

同一个窗口绑定只由当前焦点表面的适配器报告一次，不同时用 DOM 和 Flutter 各执行一次。Coordinator 保留短期 invocationId 去重表，并按 binding 设置执行中 drop 策略；repeat=false 时忽略按住产生的重复事件。去重 ID 不能被当作任意来源认证。

### WebView2 原生拦截（第二阶段）

对确实需要早于浏览器默认行为消费的组合键，使用 AcceleratorKeyPressed 原生适配器，缓存允许拦截的绑定并同步设置 Handled，然后 PostMessage/异步通知业务层。不能在同步键盘回调里等待 Dart、HTTP 或 JS 结果。

该事件只覆盖加速键，不是所有文字键的通用事件。每个 binding 的 captureOwner 由宿主能力协商确定为 surface 或 accelerator；采用 accelerator 的绑定不再装入 DOM 消费表，避免一次按键双触发。IME/编辑上下文未知时保守放行，无法保证拦截的浏览器组合不应被 UI 标为完全支持。

当前 vendored Windows 插件未暴露该快捷键入口；未来需增加窄的 native 适配接口并记录补丁，不能仅监听主 HWND 就宣称覆盖 WebView 的全部键盘输入。

### 系统全局热键（第二阶段）

HotkeyManager 在独立托盘宿主上 RegisterHotKey，使用 MOD_NOREPEAT，通过 WM_HOTKEY 查原生注册 ID 对应的应用动作。全局命名/组合键冲突由进程服务统一判断，OS 注册失败再返回 HOTKEY_UNAVAILABLE。释放时 UnregisterHotKey，不能依赖业务窗口销毁来释放。

第一项全局动作使用 Control+Shift+F9 → app.restoreMain，仅用于示例，不保证所有机器都空闲。显示主窗口后不改变其他窗口状态。后台时不调用已经失效或被导航替换的 JS 动作。

## 冲突与生命周期

- 同窗口、同 scope、同规范化组合键：拒绝冲突；web 与 window 重叠命中时 web 优先且只执行一个，输入后端安装时生成唯一有效匹配项。
- 不同窗口的 window/web 相同组合键：允许，各自独立。application/global 相同组合键：进程级冲突。
- 默认不允许覆盖 Alt+F4、复制粘贴、调试器/浏览器保留操作；能力表说明具体拒绝项。Ctrl+Alt 还需考虑 AltGr 和布局。
- document 绑定在导航、相关 handler 解绑或文档失效时自动删除；旧 generation 的 trigger 返回 STALE_SESSION。
- window 绑定在窗口真正销毁时移除，隐藏到托盘不销毁配置但不匹配本地输入。窗口重建需要由宿主重新安装，不使用旧 HWND。
- application/global 由进程服务持有；业务页面不能通过伪造 lifetime 持有后台权限。退出应用统一释放。
- JS 端 `blur/visibilitychange` 清理按下状态，避免切窗后修饰键“粘住”；快照重新安装不回放已经发生的按键。

## 错误与日志

沿用现有 INVALID_REQUEST、TIMEOUT、BRIDGE_CLOSED，并增加 SHORTCUT_CONFLICT、RESERVED_COMBINATION、UNSUPPORTED_SCOPE、UNSUPPORTED_KEY、ACTION_NOT_FOUND、OWNER_MISMATCH、STALE_SESSION、REVISION_CONFLICT、BACKEND_UNAVAILABLE、HOTKEY_UNAVAILABLE、EXECUTION_BUSY。

业务错误通过 BridgeFault(code, message) 映射到稳定响应 code；该类型已在 web_bridge 中实现并通过兼容测试。只放入允许公开的业务错误信息，其他内部异常仍统一返回 INTERNAL_ERROR。快捷键模块及其具体错误尚未接入。

AppLogger 记录绑定增删、规范化组合键、作用域、窗口 ID、revision、命中的绑定 ID、执行结果和耗时。只记录已注册快捷键相关事件，不记录所有普通文字输入，也不上传输入框内容。日志窗口不参与按键匹配。

## 设置页与 Demo 设计

开发页增加“快捷键”入口：展示组合键、scope、当前 backend、启停、冲突与应用状态。录制模式只在录制区域获得焦点时采集一次组合键，明确确认后注册；取消或失焦即退出录制，不把录制过程的按键执行成业务动作。

建议 demo：

| 示例 | 目标 | 观察点 |
| --- | --- | --- |
| Control+Shift+KeyL | app.openLogs | 焦点在 Flutter 或 WebView 都能打开同一日志窗口 |
| Control+Shift+KeyP | window.toggleAlwaysOnTop | 仅修改当前窗口，不改变主/副窗口其他状态 |
| Control+Shift+KeyY | web.toggleSubtitle | 复杂 JSON/null 参数传入当前文档，结果正常返回 |
| 全局 Control+Shift+F9 | app.restoreMain | 第二阶段：主窗口后台可唤回，副窗口保持独立 |

## 实施顺序与验收

1. 先实现纯 Dart 模型、规范化、冲突/owner/revision、动作注册表与 BridgeFault。
2. 增加 shortcutBridge、JS Shortcut SDK 和 Flutter 焦点适配器；先落地 document/window 生命周期的运行时绑定。
3. 开发页配置 UI 与三个本地 demo，接入独立日志窗口；明确 unsupported 能力与失败状态。
4. 按实际需求添加 WebView2 accelerator，再增加托盘进程级 global 热键；仅对宿主白名单动作启用。
5. 最后实现宿主配置持久化：只保存应用自有 command，不保存旧文档 token/JS 闭包；启动恢复时逐项重新验证 OS 注册结果。

验收必须包括：JS/Flutter 两种焦点、同键不同窗口、输入框/中文 IME/AltGr、按住重复、快捷键动作异步失败、动态解绑、页面导航、handler 解绑、窗口关闭到托盘、主窗口隐藏但副窗口可用、恢复窗口、全局键被占用、退出释放与配置版本冲突。只有确认 OS 热键实际注册成功才展示“生效”。

自动测试可验证模型、匹配、路由与模拟键事件；还需真实 Windows 键盘/WebView 焦点验收，模拟 DOM KeyboardEvent 不等价于物理系统热键。

## 依据

- [Flutter Shortcuts/Actions](https://api.flutter.dev/flutter/widgets/Shortcuts-class.html)：围绕焦点树建立键与动作的映射。
- [WebView2 AcceleratorKeyPressed](https://learn.microsoft.com/en-us/microsoft-edge/webview2/reference/win32/icorewebview2controller?view=webview2-1.0.3537.50#add_acceleratorkeypressed)：加速键覆盖范围、同步回调限制及 Handled 处理时机；实施须再按当前绑定的 WebView2 SDK 版本验证。
- [Win32 RegisterHotKey](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-registerhotkey)：系统注册、WM_HOTKEY、冲突/失败、MOD_NOREPEAT 和保留键限制。
- [W3C UI Events](https://w3c.github.io/uievents/#dom-keyboardevent-iscomposing)：物理键、修饰键和组合输入事件语义。
