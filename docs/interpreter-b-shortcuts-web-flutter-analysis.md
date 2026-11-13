# Web 驱动的快捷键：Flutter 对接与实现

日期：2026-11-13。Web 对接基线：conference-translation-control 的 test_yz_2.3.8（151a105a）。已在当前 Flutter shortcuts 模块内完成实现；本文替代前两版分析建议，描述实际代码和验证边界。

## 1. 业务职责

1. 应用启动，App 准备好 JS handler；Web 读取快捷键配置后主动下发，App 初始化绑定。
2. 用户设置或修改快捷键，Web 再次发送配置，App 更新注册结果并回复 Web。
3. action、具体按键和条目数量均来自 Web；microphone/channel1/Alt+M 都是示例，App 不硬编码这些业务。
4. App 监听键盘，命中当前绑定后，通过 JS 消息将该绑定的原始 action 发送给 Web，由 Web 执行业务。

Web 是此通路的业务配置来源；App 只维护运行态，不在启动时恢复另一份业务快捷键文件，不额外要求 Web 接入 ready/activate/complete。原有持久化 shortcutBridge API 继续兼容保留，其配置源、后端和握手只适用于旧通路。

## 2. 协议

Web 调用一个 raw handler，每次传入完整配置：

```javascript
await window.flutter_inappwebview.callHandler('interpreterSetShortcuts', {
  enabled: true,
  bindings: [
    {action: 'any.web.action', modifiers: ['Alt'], keys: ['M']},
    {action: 'another.action', modifiers: [], keys: ['A', 'B']},
  ],
});
```

以上 action 与组合均为示例。成功直接返回 {success:true}；失败返回 {success:false,errors:[{action,reason}]}。没有 ok/result 外层包装；App 完成配置应用后才回复，符合 Web 的5秒等待约定。

同一接口处理启动、修改、增删和启停：新增项注册，变化项替换，遗漏项移除，相同配置幂等处理。enabled=false 释放当前页面的全部绑定，恢复 true 时按最新配置注册。失败时清理旧绑定及部分新绑定，不继续执行界面无法确认的旧配置。

命中后 App 调用现有会话能力：

```dart
await session.sendToJs(
  key: 'interpreterShortcut',
  data: {'action': matchedAction},
);
```

Web 收到 receiveFlutter 的 detail={key:'interpreterShortcut',data:{action}}。action 使用命中绑定保存的字符串，不转换为原生命令或 JS 函数名。一次物理按键动作只投递一次，不附加模拟 DOM keydown/keyup。当前协议没有业务完成确认，投递不等于业务成功。

## 3. 已接入的模块

| 实现位置 | 实际职责 |
| --- | --- |
| modules/shortcuts/lib/src/domain/web_shortcut_configuration.dart | 接收 enabled/bindings/action/modifiers/keys，结构校验、重复检测与 Windows VK/OEM 键码映射；不依赖固定业务 action |
| modules/shortcuts/lib/src/application/web_shortcut_coordinator.dart | 串行完整配置替换、幂等、启停、整批失败清理、文档和配置代次过滤、原 action 回传；不持久化 |
| modules/shortcuts/lib/src/infrastructure/windows_web_shortcut_backend.dart | 通过 interpreter/shortcuts 的 page.replace 向主 engine 原生后端下发运行态绑定 |
| modules/shortcuts/lib/src/presentation/web_shortcut_bridge.dart | 注册 interpreterSetShortcuts raw handler；参数错误也进入服务清理旧绑定 |
| apps/desktop/lib/src/platform/windows/native_shortcut_transport.dart | 主 engine 统一拥有服务；接收 page.fired 并交给协调器；副窗口禁止绑定；退出时清理 |
| apps/desktop/lib/src/dev/demo_bridge.dart | App 组合入口安装业务 handler；不受 Demo UI Debug 开关限制，业务接口 Release 也可用 |
| apps/desktop/windows/runner/web_shortcut_hook.* | Windows 全局按下/松开监听；可表达组合用 RegisterHotKey 做占位检查，任意双普通键走钩子识别；原生消息投递前再次检查代次 |
| apps/desktop/windows/runner/web_shortcut_matcher.h | 平台无关的单键松开、双键完成、反向顺序、长按去重和组合消歧状态机 |
| modules/webview/lib/src/asset_webview.dart | 新 handler 同等来源校验；onLoadStart 提供独立文档 sender，避免 Web 挂载调用早于 onLoadStop；刷新/错误/销毁立即失效 |
| modules/interpretation/lib/src/presentation/interpretation_page.dart 与 apps/desktop/lib/router.dart | 连接独立文档会话与 App 快捷键服务；原有页面就绪会话及其他桥接保持原流程 |

## 4. 时序与资源释放

```mermaid
sequenceDiagram
    participant W as Web
    participant A as shortcuts 模块
    participant N as Windows
    W->>A: 启动/修改时发送完整配置
    A->>N: 替换绑定（或暂停清理）
    N-->>A: 应用结果
    A-->>W: success/errors
    N->>A: 按键命中（action、配置代次）
    A->>W: receiveFlutter / interpreterShortcut / action
    W->>W: 执行业务动作
```

App 在页面脚本前准备 handler 和 Windows 环境标志；独立文档 sender 在导航开始即建立，实际业务就绪通知仍在 onLoadStop。当前译员页面首次表单挂载发送 enabled=false，进入允许操作的工作台后发送 true，因此初始化接收不一定立即启用监听。

更新或暂停时同步撤销 Dart 投递资格，再串行应用原生配置；排队的旧代次动作被过滤。刷新、导航、错误或销毁同步失效旧 sender，并释放页面绑定。完全退出在原生 PrepareClose 开始就清理 hook/占位，同时允许 Dart 随后的空配置清理完成。最小化/失焦不视为文档失效。

## 5. 当前能力与限制

- 支持 Ctrl/Alt/Shift/Meta、字母、数字、F功能键和已映射常用键/标点；保持 Web 当前的单键或最多两键能力，包括两个普通键和纯修饰键组合。
- 单键松开触发，双键组合完成触发；长按不重复，A+B 不附加触发单键 A/B；配置更新期间已经按住的键不会误触发。
- F12、F5、Ctrl+R、Alt+Tab、Alt+F4、Win+L、Win+U 拒绝绑定，避免系统/页面操作冲突；无法注册的系统组合返回 occupied。
- 双普通键与纯修饰键采用全局观察，不保证排他占用；钩子不吞掉这些普通输入。可表达组合的系统占位由 Windows 处理。不同键盘布局、系统保留组合及权限桌面仍需针对目标机器验收。
- Plus 与 Equal 映射同一 OEM 物理键；不同语义名但相同物理组合会判重复。不支持的键返回 unsupported_combination。
- 每次最多128条、action最长128字符，作为传输资源边界；不是固定六项业务限制。
- 当前唯一注册与触发目标为主业务 WebView；副窗口返回 forbidden。其他窗口扩展需要独立所有权和路由设计。

## 6. Demo 与自动化

新增 apps/desktop/assets/web/web_shortcut_demo.js，Debug 页面可编辑完整 JSON 配置，启动自动下发；默认停用，示例F20。保存到 Web localStorage，输入聚焦暂停、离开输入恢复；事件区显示原样 action、焦点和可见性。旧持久化 API Demo 保留在另一测试区。

自动化包含：

- 模块单测：Web raw 合约、任意 action、更新/删除/暂停/恢复、幂等、失败清理、快速连续配置、导航和在途请求失效。
- 原生状态机测试：单键松开、双键/反向顺序、长按、纯修饰键、配置切换时按住键和清空。
- Demo JS 测试：启动下发、修改配置、保存、后台动作、输入暂停恢复与卸载。
- WebView Widget 测试：onLoadStop 前 sender 可用，导航和错误后旧文档不可投递。
- 显式 WEB_SHORTCUT_SMOKE_TEST 的 Debug 构建：真实 WebView → raw handler → Dart → Win32 配置 → SendInput → 原生监听 → JS action，输出 JSON 结果并退出；测试输入只允许F20～F24，普通 Demo 不调用该接口，Release 不包含注入入口。

具体构建命令和最终验证记录见 docs/shortcut-demo.md 与 docs/validation.md。真实房间的音频/语种业务和长时间后台仍属于后续业务联调；模拟桥与键盘注入不替代人工实际按键验收。
