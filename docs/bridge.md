# 可注册的多 handler 桥接框架

## 架构与职责

采用两层路由：handlerName 定义独立传输端点，method 定义端点内的业务方法。每个端点有自己的 BridgeDispatcher、Flutter 主动请求客户端和 JS 方法表；同名 method 可以出现在不同端点中，不会串用。

```mermaid
flowchart LR
  JS[JS createClient: handlerName] --> Native[WebView addJavaScriptHandler: 每个名称一个回调]
  Native --> Registry[BridgeRegistry: 名称注册/解绑/校验]
  Registry --> Dispatcher[BridgeDispatcher: method 路由/JSON/错误/超时]
  Dispatcher --> Service[注入的业务服务]
  Client[每端点 BridgeClient] --> Router[JS receive handlerName 路由]
  Router --> Methods[该端点的 JS 方法表]
```

| 层 | 职责 |
| --- | --- |
| modules/web_bridge | 纯 Dart 注册表、RPC 分发器、请求 ID/超时客户端；不引用 Flutter 或插件 |
| modules/webview | 将 registry 中每个名称绑定为真实 addJavaScriptHandler；维护文档和端点会话 |
| interpretation/application | 按系统、窗口、日志拆分方法安装函数并组合端点 |
| assets/web/bridge.js | 按名称创建/缓存客户端，处理 JS 调用、JS 方法注册及事件隔离 |
| logging | 通过 dispatcher 的 onCompleted 钩子记录端点/方法/结果/耗时，输出到独立日志窗口 |

注册表不写死业务 handler 名称。当前 demo 配置 interpreterBridge（兼容现有全部方法）、windowBridge（窗口）、logBridge（日志）和 echoBridge（单回调示例）。可继续添加自己的名称，无需修改 WebView 内部。

## Dart 注册方式

```dart
final registry = BridgeRegistry();
registry.register('orderBridge', BridgeDispatcher()
  ..register('order.get', (params) async => {'items': [null, params]})
  ..register('order.empty', (_) => null));
// 单个原生回调的快捷注册：内部 method 统一为 invoke。
registry.registerCallback('echoBridge', (params) => params);

AssetWebView(
  registry: registry,
  errorText: '页面加载失败',
  onSessionChanged: (session) { activeSession = session; },
);
```

handlerName 必须为 1–64 个 ASCII 标识符字符，以字母开头，后续允许字母、数字、点、下划线、连字符。名称和 method 按字符串精确匹配，区分大小写。重复注册会立即报错；method 不得为空。WebView 适配层在挂载和运行中注册时校验插件保留名称，禁止覆盖 onLoadResource 等内部回调。

注册表属于页面/功能组合根；拥有者在页面销毁时调用 registry.dispose。AssetWebView 借用外部 registry，只清理订阅、原生 handler 与会话；旧 dispatcher: 参数仍兼容，适配器为它创建并管理默认注册表。不要同时传 registry 和 dispatcher。

## JS 调用与反向回调

```javascript
const orders = interpreter.createClient('orderBridge');
const result = await orders.call('order.get', {query: {ids: [1, null]}});
const empty = await orders.call('order.empty');
const echo = await interpreter.createClient('echoBridge').invoke(); // null
// 为 Flutter 主动请求注册 JS 方法；返回函数用于解绑。
const unregister = orders.register('web.refresh', async params => params);
const unsubscribe = orders.onEvent(event => console.log(event.payload));
```

interpreter.createClient(name) 与 window.interpreterBridge.client(name) 等价，同一页面/名称返回同一客户端。原有 window.interpreter.call/register/onEvent 保留，默认指向 interpreterBridge。默认端点的 Flutter → JS 请求也兼容旧 SDK 的 window.interpreter.receive；使用多个命名端点时需加载新版 bridge.js。

```dart
// 仅在 onSessionChanged 提供的当前会话中使用。
final orders = activeSession.endpoint('orderBridge');
final result = await orders.client.call('web.refresh', {'items': [null, 1]});
await orders.emit('order.updated', null);
```

WebBridgeSession.endpoints 为不可变快照；client/emit 简写仍指向默认 interpreterBridge。没有配置默认名称时，应使用 endpoint(name) 或 endpoints[name]。JS receive 路由只选择指定名称的方法表；响应还通过名称和请求 ID 匹配。事件只传给相同名称的 onEvent 订阅者；取消订阅时调用 unsubscribe。

### 三种“注册”的区别

- registry.register(handlerName, dispatcher)：注册一个 native JS handler，对应插件 addJavaScriptHandler。
- dispatcher.register(method, callback)：注册 JS → Flutter 的业务方法。
- JS client.register(method, callback)：注册 Flutter → JS 的业务方法，不是在 native 再注册一个 handlerName。

## 运行中注册与解绑

```dart
registry.registerCallback('runtimeBridge', (params) => {'data': params});
registry['orderBridge']!.register('order.extra', (_) => null);
registry['orderBridge']!.unregister('order.extra');
registry.unregister('runtimeBridge');
```

适配器监听注册表变更，自动执行 addJavaScriptHandler/removeJavaScriptHandler，无需重载网页。新增名称在当前文档中获得独立客户端；解绑名称时结束该端点的 Flutter pending 请求，旧会话发送函数失效，不影响其他端点。

导航、主文档加载失败或 Widget 销毁时，所有当前端点会话都会失效；下一次加载重新创建。替换整个 registry 会解绑旧配置再应用新配置。已进入业务 handler 的异步任务不自动撤销，避免误判副作用是否完成；不会自动重试。

## 固定 JSON 协议 v1

多个 handler 共用协议，业务参数不用自行再次 stringify。请求：
```json
{"version":1,"type":"request","handlerName":"orderBridge","id":"web-orderBridge-1","method":"order.get","params":{"items":[null,{"text":"中文"}]}}
```
成功与失败：
```json
{"version":1,"type":"response","handlerName":"orderBridge","id":"web-orderBridge-1","ok":true,"result":null}
{"version":1,"type":"response","handlerName":"orderBridge","id":"web-orderBridge-1","ok":false,"error":{"code":"METHOD_NOT_FOUND","message":"Unknown method"}}
```
事件：
```json
{"version":1,"handlerName":"orderBridge","event":"order.updated","payload":null}
```

params/result/payload 可为对象、数组、JSON 标量或 null；省略参数视为 null，空对象/空数组/空字符串与 null 区分。整个信封不能为空。不传 handlerName 的旧 v1 请求仍兼容，但若提供则必须与实际 native 回调名称一致；路由不信任 payload 声称的名称。

直接使用底层 API 时仍需发送同一信封：
```javascript
await window.flutter_inappwebview.callHandler('echoBridge', {
  version: 1, type: 'request', handlerName: 'echoBridge',
  id: 'manual-1', method: 'invoke', params: null
});
```

错误包括 INVALID_REQUEST、METHOD_NOT_FOUND、TIMEOUT、INTERNAL_ERROR、HANDLER_NOT_FOUND、HANDLER_MISMATCH、BRIDGE_CLOSED。未知 method 不会调用其他端点的方法。SDK 校验 version/id/ok 及存在的 handlerName。内部异常不向 JS 泄露，onCompleted 钩子失败也不改变 RPC 结果。

Dart/JS handler 默认等待 15 秒，调用方 20 秒，JS 平台就绪等待 10 秒。超时结束等待，不取消底层业务任务。事件尽力投递，不持久化/重放。页面仍限于当前本地 HTTP origin；方法暴露由各 dispatcher 的注册表控制。

业务可抛出 `BridgeFault('REVISION_CONFLICT', 'Reload configuration')`，Dispatcher 仅公开该异常的 code/message；其他内部异常继续隐藏。JS 调用方可通过捕获异常的 `error.code` 判断业务失败，无需解析 message。非法 JSON 参数在调用 handler 前返回 INVALID_REQUEST；客户端拒绝空白方法名和结构不完整的错误响应。JS register 返回的解绑函数可重复调用，旧解绑函数不会删除后来注册的方法。

## Demo 与验证

- 网页“多 handler 验证”：分别调用 logBridge、windowBridge、echoBridge，并确认不能通过 logBridge 调用窗口方法。
- Flutter 顶栏双向箭头按钮：验证多个命名端点的 Flutter → JS 响应、事件隔离与动态注册/移除。
- Flutter 扩展按钮注册/移除 runtimeBridge；网页“调用动态 handler”使用该端点。
- 原有窗口参数、空值和复杂消息 demo 保留；“查看日志”与“发送 JS 日志”接入独立日志窗口。

统一检查为 dart run tool/check.dart，包含注册表隔离、重名/保留名验证、运行中注册、方法解绑、关闭行为及 JS 客户端响应/事件隔离。Windows 实机脚本见 validation.md；注册表 + 多个 addJavaScriptHandler + Native/JS 双向回调、事件与动态端点均已有真实 WebView 回归。


## 快捷键扩展设计（待实现）

快捷键的作用域、捕获、注册/触发、冲突与生命周期见 [快捷键方案](shortcuts.md)，配置模型见 [JSON Schema](shortcut-binding.schema.json)。采用独立 shortcutBridge、Dart 配置协调器与 JS/Flutter 焦点适配器，后台热键由进程级托盘服务持有。当前为设计契约，相关 RPC 与系统热键尚未接入。
