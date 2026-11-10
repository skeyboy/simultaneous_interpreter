# JS / Flutter 通信

通信按 pnuts-app 方式实现，只使用两条路径：

- Flutter → JS：evaluateJavascript 执行 window.dispatchEvent(new CustomEvent('receiveFlutter', {detail: {key, data}}))。
- JS → Flutter：window.flutter_inappwebview.callHandler(handlerName, {key, data})，Flutter 通过 addJavaScriptHandler 注册回调。

## Flutter 主动发送

AssetWebView.onSessionChanged 在页面加载完成后提供 WebBridgeSession；导航、加载失败和销毁使旧 session 失效。按钮在 session 为 null 时禁用。

```dart
await session.sendToJs(key: 'native.counter', data: {'count': 1});
await session.sendToJs(key: 'empty', data: null);
```

默认 data 为 {}。消息用 jsonEncode 编码，支持 JSON 对象、数组、中文及 null。sendToJs 返回 evaluateJavascript 的执行结果，仅表示脚本执行结果，不表示网页业务处理完成；不会等待 JS 回复。

```js
window.addEventListener('receiveFlutter', event => {
  const {key, data} = event.detail;
  if (key === 'native.counter') console.log(data.count);
});
// 可选 SDK 包装；返回取消监听函数
const unsubscribe = interpreter.onMessage(({key, data}) => console.log(key, data));
```

所有 Flutter 消息共用 receiveFlutter，按 key 区分业务，不再按 handlerName 路由。

## JS 调用 Flutter

先等待 flutterInAppWebViewPlatformReady（SDK 的 ready 会处理）。每次 callHandler 传一个 {key, data} 对象。注册名决定调用哪个原生 handler，消息体不能切换注册名。

```js
await interpreter.ready();
const response = await window.flutter_inappwebview.callHandler(
  'windowBridge', {key: 'window.getState', data: {}}
);
// response: {ok: true, result: ...} 或 {ok: false, error: {code, message}}
const state = await interpreter.createClient('windowBridge').call('window.getState');
```

SDK call 会解包 result，失败时抛出带 code 的 Error。BridgeDispatcher 按 key 处理 data，保留参数校验、15 秒业务超时和错误隔离。返回值通过插件原生 Promise 传递，无自建请求 ID、version、type 或响应回传消息。

BridgeRegistry 管理每个 WebView 的命名注册和动态解绑，AssetWebView 将其绑定到 addJavaScriptHandler/removeJavaScriptHandler。当前包括 interpreterBridge（系统、窗口、日志）、windowBridge、logBridge、echoBridge。单回调 handler 使用 key: invoke。动态注册示例见工作台扩展按钮。

## 清理内容

移除 BridgeClient、Flutter→JS RPC、JS register/receive、pending 请求、端点事件和 interpreter:event。无旧协议兼容层。新增业务在 workspace_bridge.dart 注册 key 处理器；网页监听 receiveFlutter 或使用 callHandler 即可。

## 验证

运行 dart run tool/check.dart。纯 Dart 测试覆盖 key/data 校验、命名 handler 隔离；JS 测试覆盖插件参数、Promise 返回值、事件与取消监听；桌面测试覆盖导航、错误后的旧 sender 失效。
