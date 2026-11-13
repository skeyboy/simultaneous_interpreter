# 全局快捷键处理综合方案

## 当前接入方式（2026-11-13 更新）

当前 Web 业务已新增并优先使用 **Web 下发完整配置 → App 绑定监听 → JS 回传 action → Web 执行业务**。调用 interpreterSetShortcuts({enabled,bindings:[{action,modifiers,keys}]} )，App 直接返回 success/errors，并发送 interpreterShortcut；不要求业务网页接入旧 SDK 的 ready/activate/complete。

Web 是该通路的配置源，App 不写死动作或默认键，不持久化恢复旧页面配置。后端已增加主 engine 的全局键盘钩子及可表达组合的系统占位检查，支持单键和双普通键；按文档生命周期注销。见[模块说明](../modules/shortcuts/README.md)、[详细对接](interpreter-b-shortcuts-web-flutter-analysis.md)、[Demo 验证](shortcut-demo.md)。

**以下原有章节是兼容保留的持久化 shortcutBridge API 设计。** 其中 Dart 唯一真值、hotkey_manager 唯一后端、固定业务 action 许可、F 键限制和握手确认均仅适用于该旧通路，不能套用于新的 Web 配置接口。

---

状态：已实现独立 modules/shortcuts 模块，接入全局注册、文件持久化、多配置域、跨 engine 配置请求、Web action 握手与完成确认。宿主仅允许白名单 action，执行目标固定主业务页；Windows 实机验收仍需按第 10 节完成。更新日期：2026-11-13。

本文替代旧版“先做 web/window，后做 global”的设计：本期直接实现 **JS 配置 → Flutter/Dart 校验、持久化与全局注册 → 系统触发 → Flutter 桥接通知 Web → Web 执行业务**。原有 Windows F5 / Ctrl+R 页面刷新继续使用现有路径，详见[页面权限与刷新](web-permissions-and-refresh.md)。

## 1. 职责与边界

- Web：录制、展示和修改快捷键；注册业务 action；接收触发消息并执行业务，例如开始/停止同传、切换字幕。
- Dart：配置唯一真值；校验、冲突检测、串行变更、磁盘持久化、启动恢复、运行状态和事件路由。
- hotkey_manager：唯一的系统快捷键注册后端，使用 `HotKeyScope.system`，负责注册、监听和注销。业务代码不另写一套 Win32 RegisterHotKey。
- 桥接：复用现有 `shortcutBridge` 命名 handler（拟新增）和 `receiveFlutter` 的 `{key, data}`，不另造 Web RPC 信封。

全局意味着应用进程存活时，无论焦点在 Flutter、WebView、其他应用，或主窗口隐藏到托盘，都可检测已注册组合键。彻底退出后没有热键监听；“下次启动仍响应”由启动时读盘并重新注册实现，不等于程序退出后仍可唤醒，也不包含开机自启。

**后台响应是本期必须满足的业务要求**：WebView 失去焦点、窗口被遮挡/最小化或隐藏到托盘时，已就绪业务页仍须收到 shortcut.fired、执行 action 并返回 shortcut.complete。不得要求用户先点击网页或恢复窗口；仅在 Dart 收到系统按键不算完成。具体后台运行策略见第 7.4 节。

```mermaid
flowchart LR
  UI[Web 设置页] -->|shortcut.bind| B[shortcutBridge]
  B --> C[Dart ShortcutCoordinator 主 engine]
  C --> S[ShortcutStore 用户本地配置]
  C --> H[hotkey_manager system]
  OS[系统键盘事件] --> H
  H -->|keyDownHandler| C
  C --> R[WebActionRouter 当前文档会话]
  R -->|receiveFlutter / shortcut.fired| WEB[Web action 表]
  WEB -->|shortcut.complete| B
```

本期业务绑定统一为 `global + application + web action`，不安装 DOM keydown 或 Flutter inapp 的同键执行器，避免一次物理按键被执行两次。录制区域的 DOM keydown 只采集配置。将来的 web/window 局部快捷键须另行设计，不混用本期模型。

## 2. 依赖与平台选择

当前仓库实际构建基线见 README：Flutter 3.47.8 / Dart 3.13.7。拟在新的 Flutter 快捷键模块中锁定：

```yaml
dependencies:
  hotkey_manager: 0.3.0
```

[0.3.0 官方版本元数据](https://pub.dev/api/packages/hotkey_manager/versions/0.3.0)声明 Dart ^3.13.0、Flutter >=3.47.0，符合当前基线；其桌面后端改用 nativeapi。实施时同步约束模块 SDK 下限并提交根 pubspec.lock，验证传递依赖及 native assets 的构建。目前[包主页](https://pub.dev/packages/hotkey_manager)展示的 0.4.0 要求 Dart 3.14+ / Flutter 3.50+，本期不直接使用。参考[官方变更记录](https://pub.dev/packages/hotkey_manager/changelog)。本模块已采用此版本；构建与验收记录见模块 README。

本期交付 Windows x64 / ARM64，两个架构都需实机构建与后台触发验收。其他桌面平台仅保留后端边界，当前工程没有对应 runner。平台差异必须经锁定版本实测后公布：Windows 全局触发以 keyDown 为基础，不依赖全局 keyUp；Linux Wayland 可能有桌面授权和组合键重分配，macOS 特殊媒体键可能需要额外权限，不直接承诺与 Windows 相同能力。接口出处见[官方用法](https://pub.dev/packages/hotkey_manager)和 [HotKeyManager API](https://pub.dev/documentation/hotkey_manager/latest/hotkey_manager/HotKeyManager-class.html)。

## 3. 项目落点与多窗口归属

当前每个原生窗口有独立 Flutter engine/isolate，均执行 `bootstrap`。各 engine 的单例、get_it 和静态 Map 不共享，不能让每个窗口读取文件并注册同一组热键。

**唯一注册者是主 engine 的应用级 ShortcutCoordinator**，在取得 `windows.getContext()` 且 `isMain == true` 后创建。主窗口隐藏到托盘时 engine 继续运行，服务不跟随 WorkspacePage/WebView dispose。副窗口和日志窗口不调用插件 register/unregisterAll，也不写配置文件。

```text
modules/shortcuts/                             # 已实现 Flutter package
  lib/interpreter_shortcuts.dart
  lib/src/domain/shortcut_binding.dart          # 纯 Dart 模型/规范化
  lib/src/application/shortcut_coordinator.dart
  lib/src/application/web_action_router.dart
  lib/src/infrastructure/hotkey_manager_backend.dart
  lib/src/infrastructure/shortcut_store.dart
modules/interpretation/lib/src/application/shortcut_bridge.dart
apps/desktop/lib/src/bootstrap.dart             # 主 engine 初始化与退出
apps/desktop/lib/src/platform/windows/native_shortcut_transport.dart
apps/desktop/windows/runner/shortcut_channel.cpp/.h
apps/desktop/assets/web/shortcuts.js             # Web SDK，拟新增
```

原生 `interpreter/shortcuts` 通道仅负责跨 engine 转发，不做系统键盘注册：副窗口请求由 runner 转给主 engine；触发消息按目标文档转发回业务窗口。参考现有 `NativeLogTransport` 与 runner 的日志汇总通路，新增关联 ID、超时和窗口销毁清理；不能把主 engine 的 WebBridgeSession 对象跨 isolate 传递。runner 从实际调用窗口补充上下文，JS 不能自报 HWND 以操作其他窗口。

本期只开放稳定目标 `business.main`（主业务 WebView），不向日志页、开发页或全部副窗口广播。副窗口设置页可编辑同一份配置，但执行目标不随最后一次编辑窗口变化。后续多业务窗口需增加宿主分配、跨重建稳定的逻辑目标，禁止持久化运行期 HWND。

## 4. 配置模型与状态

绑定结构见 [JSON Schema](shortcut-binding.schema.json)，示例见 [shortcut-bindings.json](examples/shortcut-bindings.json)。例如：

```json
{
  "id": "interpretation.toggle",
  "label": "开始或停止同传",
  "scope": "global",
  "lifetime": "application",
  "key": {"code": "F9", "modifiers": ["Control", "Shift"]},
  "action": {
    "kind": "web", "id": "web.toggleInterpretation",
    "params": {"source": "hotkey"}
  },
  "target": "business.main",
  "enabled": true,
  "trigger": "keyDown",
  "throttleMs": 300
}
```

| 字段 | 约定 |
| --- | --- |
| id | 业务稳定 ID，修改组合键保持不变；同一配置域内唯一 |
| key.code | 物理键 code，Dart 通过显式白名单映射 PhysicalKeyboardKey，不解析展示字符串 |
| key.modifiers | Control、Alt、Shift；去重并按此顺序规范化，不区分左右 |
| action.id / params | Web 动作白名单 ID 和 JSON 数据；params 缺省为 null；不保存 JS 函数、脚本或任意原生方法名 |
| scope / lifetime | 本期固定 global / application，页面刷新、关闭不删除持久绑定 |
| target | 本期固定 business.main，由宿主解析为当前窗口/文档 |
| enabled | 用户期望状态，缺省 true；不等于系统注册成功 |
| trigger / throttleMs | 固定 keyDown；节流默认 300ms，允许 100–2000ms |

首期仅开放 F1–F24（排除 F12），必须含 Control 或 Alt，可加 Shift；示例 Control+Shift+F9 仍可能被占用。功能键减少不同键盘布局的歧义。其他 code、Meta/Win、纯修饰键、连续序列和媒体键返回 UNSUPPORTED_KEY；系统保留组合直接拒绝。未来支持字母键时先验证物理/逻辑键及 AltGr 布局，不能把 KeyboardEvent.code 当作各平台虚拟键码。

配置另由宿主添加 `profileId`（如内置内容 builtin），不是 JS 可随意覆盖的字段。在线页面按获准的 scheme/host/port 绑定配置域；本地静态服务端口随机，使用宿主分配的稳定内容标识，不持久化随机 loopback origin。切换网站或内容目录不得把旧配置的 action 发给新页面。

每项返回 `registrationState`（disabled / registered / failed）与 `deliveryState`（ready / webNotReady / actionUnavailable），以及可选 lastError。配置域未激活时不注册；恢复配置不会覆盖其他域。`registered + webNotReady` 表示已监听，但当前没有可执行网页业务；设置页必须分开展示。Web ready 状态、文档代次、运行中 invocationId 都不写盘。

## 5. 桥接契约

沿用[当前桥接协议](bridge.md)：

```javascript
const shortcuts = interpreter.createClient('shortcutBridge');
const state = await shortcuts.call('shortcut.list', null);
// 原始调用等价于：
// flutter_inappwebview.callHandler('shortcutBridge', {key:'shortcut.list', data:null})
// 返回 {ok:true,result:...} 或 {ok:false,error:{code,message}}，SDK 自动解包。
```

`shortcutBridge` 由 `@BridgeApi` / `@BridgeMethod` 声明，加入模块生成绑定，再在 `createWorkspaceRegistry` 和应用 demo 组合根提供实例。只在获准配置页面安装该能力。校验主 frame、当前源、窗口、配置域和文档代次在宿主完成；现有 Registry 没有这些快捷键授权规则，实施必须补上，不能把 JS 提交的 target/actionId 当作权限证明。

| JS → Dart key | data | result |
| --- | --- | --- |
| shortcut.capabilities | null | backend、允许键、scope、target、节流策略、初始化状态 |
| shortcut.list | null | revision、bindings、逐项 registrationState/deliveryState |
| shortcut.check | binding、expectedRevision | 当前 revision、规范化组合键、配置冲突列表及系统可用性 unknown；仅预检查，不注册、不保存 |
| shortcut.bind | binding、expectedRevision、operationId | binding、revision、运行状态；仅新建，同定义重试幂等 |
| shortcut.update | 完整 binding、expectedRevision、operationId | 与 bind 相同；必须存在同 id |
| shortcut.unbind | id、expectedRevision、operationId | removed、revision、清理状态 |
| shortcut.setEnabled | id、enabled、expectedRevision、operationId | binding、revision、运行状态 |
| shortcut.retry | id | 对已保存的失败项重新尝试注册，不改变配置 revision |
| shortcut.ready | actionIds 数组 | 宿主分配的 documentGeneration、revision、当前快照 |
| shortcut.activate | documentGeneration | 当前文档已安装监听器与代次，开放触发投递 |
| shortcut.complete | invocationId、documentGeneration、status、result 或 error | accepted；限当前目标文档及待处理调用 |

所有写操作由主协调器串行，expectedRevision 必填；旧版本返回 REVISION_CONFLICT 后重新 list。operationId 用于同一写请求超时后的查询/重试去重，同 ID 不同内容拒绝。现有 Dispatcher 超时不代表取消底层变更；超时后先 list，对照目标绑定与 revision 确认，不能直接提交相反操作。服务端保留有限操作结果缓存，重启后通过配置快照核实。

没有 `shortcut.trigger` 公共接口：Web 不上报按键执行全局动作，真正的触发来源是插件回调。

Dart → JS 通过 `session.sendToJs(key: ..., data: ...)`：

| key | 用途 |
| --- | --- |
| shortcut.changed | revision 与变更 ID 提示；事件无重放，页面应重新 list |
| shortcut.status | 注册/投递状态改变，更新设置页 |
| shortcut.fired | 发给唯一目标文档，执行指定业务动作 |

`shortcut.fired` 的 data 示例：

```json
{
  "invocationId": "processRandom-42",
  "bindingId": "interpretation.toggle",
  "actionId": "web.toggleInterpretation",
  "params": {"source": "hotkey"},
  "revision": 8,
  "documentGeneration": 12,
  "occurredAt": "2026-11-12T02:00:00.000Z",
  "expiresAt": "2026-11-12T02:00:02.000Z"
}
```

invocationId 用于业务去重和完成确认，不替代插件已有的 RPC Promise。`sendToJs` 成功只表示脚本被执行，不能据此记录“业务成功”。Web 执行完成必须调用 shortcut.complete。超时记为结果未知，不自动重发，防止开/关业务被反转两次。

消息有效期默认 2 秒；Web 在开始执行业务前校验 expiresAt，过期回报 status=skipped，不执行动作。有效期用于异常卡顿后的过期保护，不能作为正常后台运行时丢弃快捷操作的理由；正常后台必须保持业务执行链路畅通。过期、发送失败或执行超时均记录失败/未知并展示“后台快捷操作未完成”，恢复界面时可查看，不自动补执行。投递门禁使用单调时钟，跨端有效期使用同机 UTC 时间。

## 6. 保存、修改与重启恢复

### 6.1 磁盘记录

主 engine 独占 ShortcutStore；建议在 Windows 当前用户 LocalAppData 下的 `SimultaneousInterpreter/shortcuts.json` 保存，不写安装目录或 Web localStorage。路径由宿主目录服务获取，未来平台通过应用支持目录适配。运行多实例时由进程锁保证一个注册/写入拥有者，第二实例只激活第一实例或提示已有实例，不竞争文件和热键。

```json
{
  "schemaVersion": 1,
  "revision": 8,
  "profiles": [
    {"profileId": "builtin", "bindings": []}
  ]
}
```

bindings 元素采用第 4 节结构。保存 schemaVersion、配置 revision、enabled 和业务 action；插件 HotKey JSON 可作内部转换材料，不作为持久化业务协议。不能只调用 HotKey.toJson 就认为具备自动恢复。加载时填充缺省值并验证，文件损坏保留原文件并显示错误，尝试最近一次有效备份；未知较高版本只读且禁止覆盖。迁移失败不清空用户配置。

保存采用同目录临时文件 → flush → 经验证的 Windows 原子替换（目标已存在时可用 ReplaceFileW）并维护有效备份。不得先删旧文件再重命名。替换前再次核对磁盘 revision；异常断电后以有效主文件/备份恢复，不读取半写入文件。

### 6.2 运行期变更

```mermaid
sequenceDiagram
  participant W as Web 设置页
  participant C as 主 ShortcutCoordinator
  participant H as hotkey_manager
  participant S as ShortcutStore
  W->>C: bind/update + expectedRevision + operationId
  C->>C: 授权、规范化、白名单、组合键冲突校验
  C->>H: await register(候选 HotKey)
  H-->>C: 成功 / PlatformException
  C->>S: 原子保存候选配置与新 revision
  S-->>C: 写入成功 / 失败
  C->>C: 切换当前生效版本与回调门禁
  C->>H: await unregister(旧 HotKey)
  C-->>W: 配置、revision、实际状态
```

- 新建/换键先尝试注册候选键，候选回调在提交前不投递；候选失败保留旧配置和旧键，不返回成功。
- 保存失败则注销候选键并继续使用旧配置；回滚失败显示 RECOVERY_REQUIRED，列出实际保留的注册，禁止模糊地显示“已保存”。
- 保存成功后切换生效映射，旧回调立即被版本门禁拒绝，再注销旧键；旧键清理失败记录 cleanupPending 并重试，不能谎称全部已清理。
- 同键仅修改 params/label 不重复注册，提交后回调查询当前绑定；禁用/删除先落盘再关闭投递门禁并注销。若落盘失败保留原行为。禁用仍须检查门禁，避免注销失败后继续执行业务。
- OS 注册与磁盘不是同一事务，崩溃恢复始终以最后完整保存的配置重新注册；不声称绝对原子。可恢复记录与实际状态要能在 list 中查到。

### 6.3 启动恢复

1. `WidgetsFlutterBinding.ensureInitialized()`，安装日志，取得窗口上下文；仅主 engine 初始化服务。
2. 获取单实例/配置锁，读盘、校验 schema、迁移和内容配置域。开发启动页未选内容时仅加载配置，选定后再激活对应域。
3. 主服务在自己独占插件后端的前提下清理热重启遗留；只允许这里调用 unregisterAll，不能由每个 WebView 初始化时调用。
4. 对 enabled 的绑定逐项 await register；一项失败不影响其他项，失败配置仍保存并显示原因，允许 shortcut.retry。
5. 不等待 Web ready 即完成系统注册；若 Web 尚未就绪，标记 webNotReady 并丢弃该期间的触发，不缓存按键。
6. Web 安装 action 表并完成 ready/activate 握手后恢复投递；不要求 JS 再次 bind，也不通过启动默认值覆盖持久配置。

恢复成功的标准是 OS 注册成功，而不是从文件解析出一条记录。插件初始化失败时应用继续启动，capabilities/status 明确 backendUnavailable。

### 6.4 冲突检测、提示与处理

冲突判断始终由主协调器执行，设置页的预检查仅辅助交互。组合键按 `scope + 规范化 modifiers + code` 比较；更新时排除同一个 bindingId 的旧记录。同一激活配置域中，即使已有项 disabled 或注册失败，也保留组合键配置占位，避免之后启用时出现含糊的归属。不同未激活配置域可保存同键，但仅激活域参与 OS 注册；切换前必须完成旧域注销。

| 情况 | 给用户的提示示例 | 处理入口与服务端行为 |
| --- | --- | --- |
| 本应用已有同键动作 | “Ctrl+Shift+F9 已分配给「开始或停止同传」，本次设置未保存。”；停用项注明“已配置，当前停用” | “重新录制”“查看已有绑定”“取消”；不自动覆盖 |
| OS 明确返回按键占用 | “Ctrl+Shift+F9 无法注册，已被系统或其他程序占用。原快捷键仍有效。”；新建时省略原快捷键句子 | “更换组合键”“释放占用后重试”“取消”；不抢占其他程序，不猜测进程名 |
| 后端只返回一般注册错误 | “快捷键注册失败，请更换组合键或稍后重试。” | 保留旧配置，记录诊断；不能把所有异常都归类为冲突 |
| 系统保留或不支持 | “该组合键为系统保留或当前版本不支持，请重新录制。” | 拒绝注册；不允许“强制绑定” |
| 两个设置页并发修改 | “快捷键配置已被其他窗口更新，请刷新后重新保存。” | REVISION_CONFLICT，拉取快照，不覆盖较新配置 |
| 重启恢复时被占用 | “已保存，但当前无法注册；可更换组合键或释放占用后重试。” | 保留用户配置，registrationState=failed；其余无冲突项照常注册 |

交互与执行顺序：

1. 录制完调用 shortcut.check，展示规范化组合键及已有动作名称；有冲突时禁用普通“保存”。预检查不试注册 OS 热键，系统可用性返回 unknown，不能显示“系统保证可用”。
2. 点击保存后，Dart 在串行队列中重新检查 revision、配置占位和系统保留表，再 await 插件注册。预检查通过不能跳过正式校验，OS 最终注册结果才决定是否可用。
3. 配置冲突返回 SHORTCUT_CONFLICT，已识别的系统占用返回 HOTKEY_UNAVAILABLE；不写新配置、不增加 revision，更新时旧键继续工作。页面保留用户输入，显示行内错误，并重新 check/list 获取最新归属。
4. 若用户确实要把已有组合键用于另一个动作，点击“查看已有绑定”进入原动作设置，明确删除或改键并成功保存后，再返回新动作重新 check/保存。单纯停用旧动作不释放配置占位。本期不提供隐式抢占、“一键覆盖”或交换两个动作的非原子操作。
5. 系统占用解除后，已保存失败项使用 shortcut.retry；未保存的候选使用新的 operationId 再次 bind/update。retry 自身也要串行、重新检查冲突，不改持久 revision。取消编辑不改 OS 或磁盘配置。
6. 启动加载发现文件中同域多个 id 占用同键，将该冲突组全部标记 failed 并提示修复，保留原文件，其余项继续恢复；不以文件顺序决定谁抢先注册。旧域注销失败时停止新域激活，显示清理失败，防止跨域重复归属。

shortcut.check 的拟定 result 示例：

```json
{
  "revision": 8,
  "normalizedKey": {"code": "F9", "modifiers": ["Control", "Shift"]},
  "canSubmit": false,
  "systemAvailability": "unknown",
  "conflicts": [
    {"bindingId": "interpretation.toggle", "label": "开始或停止同传", "enabled": true}
  ]
}
```

check 只返回调用者获准配置域的信息。沿用当前错误信封 `{ok:false,error:{code,message}}`；现有 BridgeFault 不支持结构化 details，因此冲突列表由 check/list 提供，不能假设错误响应自动携带绑定对象，也不能通过解析中文 message 判断冲突类型。

保存成功需同时显示当前组合键与实际注册状态；只有 OS 注册和持久化均成功才提示“快捷键已保存并生效”。更新失败提示“本次设置未保存，原快捷键仍有效”；若旧键本身已不可用或回滚失败，则改为实际状态提示，不使用该句。启动冲突按绑定聚合提示一次并保留设置页状态，后台不弹阻塞对话框、不抢前台；用户打开应用后仍能看到未解决项。

## 7. 触发、确认与页面生命周期

### 7.1 单次触发

1. keyDownHandler 根据内部注册 ID 找当前有效绑定；拒绝旧版本、disabled、未激活配置域或清理中的回调。
2. 协调器按 binding 使用单调时钟做 throttle，若该业务仍有待确认调用则 drop；生成进程随机前缀的 invocationId。
3. Router 确认目标文档有效且 ready，并且 actionId 已由该文档声明；未就绪记录 skipped，不自动打开窗口、抢焦点或排队。
4. 固定当前 documentGeneration，创建 pending 记录（先于发送），调用 WebBridgeSession.sendToJs。目标是后台/托盘中的同一业务页，不把动作广播给副窗口。
5. Web 检查代次、动作表、invocationId 去重，执行业务并回 shortcut.complete。
6. Dart 校验完成消息的实际来源和 pending 记录；记录 succeeded/failed，释放运行门禁。默认 5 秒未完成记 unknown 并释放；迟到确认只更新日志，不再次执行。

Windows 不能依赖全局 keyUp 实现“按住一次只触发一次”。本期明确为 **300ms 节流 + 待确认期间 drop**，按住足够久且业务已完成后仍可能再次触发。对需要严格一次的开关动作，Web 应提供显式目标状态/业务幂等保护；严格按下/释放策略需后续扩展后端，不能把节流描述为精准去重。动作超过超时仍可能继续运行，Web 也要按 action 做互斥。

### 7.2 Web 接入示意

下列是拟定接口示例，不是现成 shortcuts.js；`toggleInterpretation` 由业务提供。

```javascript
const client = interpreter.createClient('shortcutBridge');
const actions = new Map([
  ['web.toggleInterpretation', async params => toggleInterpretation(params)],
]);
let generation = null;
const seen = new Map(); // 正式 SDK 按 TTL 与数量上限清理
const stop = client.onMessage(async ({key, data}) => {
  if (key !== 'shortcut.fired' || data.documentGeneration !== generation) return;
  const action = actions.get(data.actionId);
  if (!action || seen.has(data.invocationId)) return;
  seen.set(data.invocationId, Date.now());
  let completion;
  try {
    if (Date.now() > Date.parse(data.expiresAt)) {
      completion = {status: 'skipped', result: {reason: 'expired'}};
    } else {
      const result = await action(data.params);
      completion = {status: 'succeeded', result: result ?? null};
    }
  } catch (error) {
    completion = {status: 'failed', error: {code: 'WEB_ACTION_FAILED', message: String(error)}};
  }
  try {
    await client.call('shortcut.complete', {
      invocationId: data.invocationId,
      documentGeneration: data.documentGeneration,
      ...completion,
    });
  } catch (error) {
    console.warn('快捷键执行结果未确认', error); // 不自动再次执行 action
  }
});
await client.ready();
const ready = await client.call('shortcut.ready', {actionIds: [...actions.keys()]});
generation = ready.documentGeneration;
await client.call('shortcut.activate', {documentGeneration: generation});
// ready 只声明动作；activate 到达后才开放投递，避免 ready 响应前触发消息被丢弃。
// 若宿主 WebBridgeSession 尚未创建，返回 WEB_NOT_READY，SDK 等待加载完成后重试 ready。

// 仅用户点击“保存”时提交，不在每次页面加载时自动覆盖：
const {revision} = await client.call('shortcut.list', null);
await client.call('shortcut.bind', {
  operationId: crypto.randomUUID(), expectedRevision: revision,
  binding: {
    id: 'interpretation.toggle', scope: 'global', lifetime: 'application',
    key: {code: 'F9', modifiers: ['Control', 'Shift']},
    action: {kind: 'web', id: 'web.toggleInterpretation', params: null},
    target: 'business.main', enabled: true, trigger: 'keyDown', throttleMs: 300,
  },
});
// 页面真正卸载时调用 stop()；失焦/切到后台时保持监听，不删除持久绑定。
```

正式 SDK 在 ready/activate 后主动 list，changed 后再次同步；桥接断开时显示不可用。ready 应验证 action 白名单并先关闭投递，activate 校验实际来源和当前代次后才开放；不能让任意页面通过声明 actionId 获取其他配置域的触发。动作表变化时重新完成这两步。

### 7.3 生命周期规则

| 情况 | 系统注册 | Web 路由 |
| --- | --- | --- |
| 主窗口隐藏/失焦/最小化 | 保持 | 当前文档 ready 时继续发送 |
| WebView blur / document.hidden / Flutter inactive | 保持 | 保持监听器和 ready，不以焦点/可见性拦截执行 |
| 页面刷新、导航、加载失败 | 保持配置和注册 | 立即撤销旧文档 ready；新代次重新声明 action |
| SPA 卸载业务组件 | 保持 | SDK 更新 ready 的 actionIds，撤下的动作标记 unavailable |
| 主业务 WebView 销毁 | 保持 | 无目标则跳过，不转给其他页面 |
| 副窗口或日志窗口关闭 | 主服务保持 | 清理该窗口会话/转发 pending，不影响主目标 |
| 切换获准内容配置域 | 注销旧域、注册新域 | 清空旧 ready，按新域校验目标 |
| 托盘明确退出 | 主服务注销自己持有的全部键并释放锁 | 先停止投递，再销毁 WebView 和 engine |
| 进程异常终止 | OS 释放进程所属注册 | 下次启动从有效磁盘记录恢复 |

沿用 AssetWebView.onSessionChanged：session 为 null 就不可投递；导航使旧 sender 失效。只重建业务 WebView 不重建主注册服务。全局键可能影响其他应用输入，不能按当前网页 input/IME 焦点决定 OS 注册是否生效；录制时应通过宿主暂时暂停对应业务投递，结束/失焦恢复，避免按键录制同时执行业务。

### 7.4 WebView 失焦与后台业务执行保障

后台运行不撤销 ready。`FocusNode.hasFocus`、`document.hasFocus()`、`document.hidden`、`visibilityState`、Flutter inactive/hidden 状态都不能作为全局快捷操作的拒绝条件；主服务不随 blur 注销热键。Web 的 receiveFlutter 监听器和业务 action 表放在应用根层，不能在 visibilitychange 时卸载或等待 focus 才重新安装。

宿主在后台保持主 engine、Dart 消息循环、WebView controller、文档及桥接存活；隐藏和最小化只改变窗口展示，不 dispose WebView、不切换到空白页、不因失焦把 session 置空。新建的跨 engine 快捷键通道仅按真正退出/销毁判断不可用，不能把 `backgrounded_ == true` 当作桥接关闭条件。

对绑定全局 action 的业务 WebView 采用持续运行策略：

- 禁止在失焦、最小化、托盘隐藏时调用 `controller.pause()` / WebView2 TrySuspend；暂停渲染动画与暂停业务执行必须分开。
- 若检测到 WebView 已被其他策略挂起，在原生层调用 `ICoreWebView2_3.Resume()` 后再投递同一次调用，仍使用原 invocationId，并受原有效期限制；不能先发一遍再无条件重发，也不能通过显示窗口来恢复脚本。
- 当前 vendored Windows 插件的 `InAppWebView::pause()` 会设置 IsVisible=false 并调用 TrySuspend，`resume()` 会设置 IsVisible=true。因此必要时新增仅恢复执行的窄接口，保留原窗口/控制器可见性，不直接套用会改变显示状态的恢复路径。[微软 Resume / TrySuspend 文档](https://learn.microsoft.com/en-us/microsoft-edge/webview2/reference/win32/icorewebview2_3?view=webview2-1.0.3537.50)明确 Resume 可在 controller 不可见时调用。
- 当前 runner 的 HideToTray 只调用 ShowWindow(SW_HIDE)，未在该函数中销毁 engine 或调用 pause；这是可复用的基础，不代表已验收后台 Web action。不得为了响应热键调用 RestoreFromTray、SetForegroundWindow 或 MoveFocus。

Web 收到 shortcut.fired 后直接进入业务服务，不依赖 requestAnimationFrame、动画完成、DOM 重绘、setInterval 轮询或“窗口可见后执行”。UI 重绘可在恢复显示后补齐，但业务状态变更与 complete 确认必须在后台完成。业务若依赖用户激活权限，需在前台初始化时满足相应条件，不能把桥接通知当作浏览器真实用户手势。

[WebView2 定时器策略](https://learn.microsoft.com/en-us/dotnet/api/microsoft.web.webview2.core.corewebview2settings)有前后台差异，不能仅调大超时就宣称后台支持。正常运行目标为收到系统回调后 2 秒有效期内开始 Web action、5 秒内返回确认；业务耗时另行记录。后台持续 1、5、30 分钟后均须实测；重复过期或无确认视为后台能力缺陷，必须修复运行策略再交付。

后台运行与页面未就绪/崩溃/销毁分开处理：后者才标记 webNotReady 或投递失败，保留系统注册并显示错误；不把正常失焦误判为 unavailable。系统休眠、应用彻底退出不属于本条后台运行范围。

## 8. 插件适配示意

使用官方稳定的 HotKeyManager 接口，限定主服务调用；下面仅演示插件层，未包含存储事务、节流和会话门禁：

```dart
import 'package:flutter/services.dart';
import 'package:hotkey_manager/hotkey_manager.dart';

Future<HotKey> registerExample(void Function() onPressed) async {
  final hotKey = HotKey(
    identifier: 'builtin.interpretation.toggle',
    key: PhysicalKeyboardKey.f9,
    modifiers: [HotKeyModifier.control, HotKeyModifier.shift],
    scope: HotKeyScope.system,
  );
  try {
    await hotKeyManager.register(hotKey, keyDownHandler: (_) => onPressed());
    return hotKey; // Coordinator 必须保留实际注册对象，用于更新和注销
  } on PlatformException {
    rethrow; // 上层归一为稳定业务错误，不忽略失败
  }
}

Future<void> unregisterExample(HotKey hotKey) => hotKeyManager.unregister(hotKey);
```

异步业务通过协调器的受控队列执行并捕获异常，不让 void 回调内的 Future 错误泄漏。稳定配置 id 与插件注册实例 ID 分开：同一绑定换键时，候选注册使用独立实例标识，防止插件把新旧两项视为同一个注册。删除/退出使用保留的对象精确注销；常规修改不调用 unregisterAll。

## 9. 错误、日志与设置体验

| 错误码 | 处理 |
| --- | --- |
| INVALID_REQUEST / UNSUPPORTED_KEY / UNSUPPORTED_SCOPE | 字段或能力不支持，提示合法范围 |
| SHORTCUT_CONFLICT | 当前配置域已有组合键配置占位，通过 check/list 提供允许公开的归属 |
| HOTKEY_UNAVAILABLE | OS 占用/保留或注册失败，保留旧绑定；不能可靠识别时不声称知道占用进程 |
| REVISION_CONFLICT | 重新 list 后由用户再次保存 |
| PERSISTENCE_FAILED / RECOVERY_REQUIRED | 保存或回滚失败，展示真实配置与运行状态 |
| FORBIDDEN / STALE_SESSION | 页面/配置域未授权或旧文档调用，拒绝副作用 |
| WEB_NOT_READY / ACTION_NOT_FOUND | 更新状态，重新 ready；不回放触发 |
| BACKEND_UNAVAILABLE | 保留配置，允许显式重试 |
| TIMEOUT / BRIDGE_CLOSED | 与现有桥接一致；结果可能未知，通过 list/日志核实 |

使用现有 BridgeFault 暴露稳定 code/message，内部异常细节仅进 AppLogger。日志包含绑定 ID、revision、目标逻辑 ID、代次、invocationId、注册/保存/投递/业务完成结果和耗时；不记录所有普通按键，也不默认记录完整业务 params。副窗口日志沿用当前汇总机制。

设置页展示“已保存”“系统已注册”“网页可执行”三个维度；支持录制、保存、启停、删除、冲突提示和重试。录制仅允许白名单键，需用户明确保存；取消不改配置。无法向后台网页投递时显示原因，避免仅凭设置成功显示“业务可用”。

## 10. 实施步骤与验收

1. 新增模块及锁定依赖，先在 Windows x64 / ARM64 验证插件注册、后台触发、注销、native assets 和热重启。
2. 实现配置模型、唯一主协调器、跨 engine 转发、单实例锁、ShortcutStore 原子写入及版本迁移。
3. 接入 shortcutBridge 与生成器、冲突预检查、当前文档路由、ready/activate/fired/complete 和 Web action SDK。
4. 接入设置页冲突提示与处理、启动恢复、后台 WebView 持续运行策略、托盘退出清理、状态和日志；端到端演示后台“开始/停止同传”。

| 验收场景 | 必须结果 |
| --- | --- |
| JS 绑定与修改、禁用、删除 | OS 与磁盘一致；失败不伪报成功 |
| 两个设置入口并发、RPC 超时后重试 | revision 拒绝旧写入，operationId 避免重复副作用 |
| 退出后重启，网页不再 bind | 自动重新注册；ready 后直接触发 Web action |
| 窗口后台、焦点在其他应用、隐藏到托盘 | 目标 Web 业务执行一次允许的调用，副窗口不跟随变化 |
| 网页未加载、刷新、导航到别的配置域 | 旧文档不可收消息；无积压回放和跨站执行 |
| 组合键被其他程序占用 | 返回明确失败，旧配置/旧键可用；其他绑定正常恢复 |
| 同键绑定到两个动作、含停用项、修饰键顺序不同 | check 与保存均识别相同组合键，展示已有动作，不覆盖；用户改键/删除后才释放占位 |
| check 通过后其他窗口/程序抢先使用该键 | 正式保存再次校验并提示失败，保留输入与旧有效配置 |
| 启动文件中出现同域重复组合键 | 冲突组全部失败并可修复，其余项正常；不静默选择首项 |
| WebView 失焦，焦点在 Flutter 控件或其他应用 | 仍收到 fired 并回 complete，业务状态实际改变；不依赖 DOM keydown |
| 最小化/托盘隐藏持续 1、5、30 分钟后触发 | 有效期内开始业务并确认，原窗口保持隐藏/最小化，其他窗口和前台应用不受影响 |
| 后台恢复时曾被挂起 | 在不可见状态恢复执行后投递；不抢焦点、不重复执行业务；异常过期可查 |
| 磁盘只读/满、损坏配置、较高 schemaVersion | 失败/恢复状态可见，不丢失有效配置 |
| 持续按住、快速连按、业务超过超时 | 满足节流与互斥规则；unknown 不自动重发 |
| 主/副/日志三个 engine、窗口反复创建销毁 | 只有主 engine 注册和写盘，副窗口不清空全局热键 |
| 热重启、异常终止、明确退出 | 无重复注册；退出释放，重启按有效配置恢复 |
| x64 / ARM64 真键盘与 WebView 焦点 | 实机验证通过，模拟 DOM KeyboardEvent 不能替代 |

自动验证重点：规范化与冲突、存储故障回滚/恢复、并发 revision、启动逐项注册失败、过期文档拒绝、触发节流和业务完成去重。Debug 已实现其中主窗口与内置页面的验证路径；模拟测试和真实测试入口分开，生产版完整能力仍须逐项落地与验收。


2026-11-13：快捷键业务已提取为独立模块，生产入口、配置域隔离、文件保存和多语言错误提示说明见 [模块文档](../modules/shortcuts/README.md)。Debug 模拟测试继续独立，真实测试复用模块；早期 Debug 注册表数据不覆盖新文件配置。
