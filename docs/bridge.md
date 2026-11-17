# JS / Flutter 通信

通信使用 flutter_inappwebview，基础框架支持以下交互：

- Flutter → JS：evaluateJavascript 执行 window.dispatchEvent(new CustomEvent('receiveFlutter', {detail: {key, data}}))。
- JS → Flutter：window.flutter_inappwebview.callHandler(handlerName, {key, data})，Flutter 通过 addJavaScriptHandler 注册回调。
- JS → Flutter 原生参数模式：`callHandler(handlerName, ...args)`，通过 `BridgeRegistry.registerRawCallback` 注册，保留参数列表与原始返回值。
- Flutter → JS 函数调用：`WebBridgeSession.callJsFunction(name, arguments: [...])`，调用网页全局函数并等待同步或 Promise 结果。

URL 网页现有交互方式及基础接口示例见 [网页 JS 接入说明](web-page-js-integration.md)。具体业务 handler 由宿主显式注册，框架不自动安装版本、音频、下载或支付接口。

2026-11-17：桌面宿主通过 `packages/app_update` 显式注册 `getFlutterVersion` 和 `appUpdate` 原生参数 handler。更新状态使用 receiveFlutter 的 `appUpdateStatus`，兼容下载事件 `apkDownloadProgress` 的 progress 为 0～100；下载校验完成后由应用自动安装并重启，无需 Web 再发 install。配置、可信来源限制及 Web 客户端见 [更新模块](../packages/app_update/README.md)。

Debug 主窗口内置 demo 已新增 shortcutBridge，复用上述 key/data 请求与 receiveFlutter 消息；由 Dart 使用 hotkey_manager 注册、持久化及启动恢复，触发后由 Web 执行业务。测试入口与实际范围见[快捷键 demo](shortcut-demo.md)；生产版规划、ready/activate 握手与执行完成确认见[快捷键综合方案](shortcuts.md)。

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

所有 Flutter 事件消息共用 receiveFlutter，按 key 区分业务，不再按 handlerName 路由。需要兼容网页现有全局函数时，可另用 callJsFunction；它不经过 receiveFlutter。

## JS 调用 Flutter

先等待 flutterInAppWebViewPlatformReady（SDK 的 ready 会处理）。使用 key/data 模式时，每次 callHandler 传一个 {key, data} 对象。注册名决定调用哪个原生 handler，消息体不能切换注册名。原生参数模式保留零个、一个或多个参数，不做 key/data 解包。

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

## 注解与自动注册

静态业务接口使用 `interpreter_web_bridge` 提供的 `BridgeApi`、`BridgeMethod` 和 `BridgeModule` 注解，注册代码由 `interpreter_web_bridge_generator` 通过 build_runner 生成。注解不会在运行时扫描或自行执行；每个 WebView 创建自己的模块绑定对象和 Registry。

```dart
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';

part 'example_bridge.g.dart';

@BridgeApi(handlers: ['interpreterBridge', 'exampleBridge'])
class ExampleApi {
  @BridgeMethod('example.echo')
  Object? echo(Object? data) => data;

  @BridgeMethod('example.status')
  Map<String, Object?> status() => {'ready': true};
}

@BridgeModule(apis: [ExampleApi])
class ExampleModule {}

BridgeRegistry createExampleRegistry() {
  final registry = BridgeRegistry();
  ExampleModuleBindings(exampleApi: ExampleApi()).registerInto(registry);
  return registry;
}
```

生成的 `<模块类名>Bindings` 构造器要求传入每个 API 实例，参数名为 API 类名首字母小写；与 Dart 关键字或绑定对象成员重名时追加 `Api` 后缀。服务依赖由调用方通过 API 构造器提供，生成器不查找全局容器。API 可以在其他文件或依赖包中，模块须显式导入这些类型，支持 import 前缀；跨包模块汇总通过 `apis` 类型列表完成。

- `BridgeApi.handlers` 声明该类全部注解方法的暴露范围。同一 handler 下来自不同 API 的方法合并到一个 Dispatcher；不同 handler 下允许相同 key。
- `BridgeMethod` 只用于公开、具体、非泛型实例方法，支持无参或一个位置参数 `Object?`。参数解析由业务方法完成，抛出 `FormatException` 会继续转换为 `INVALID_REQUEST`。未注解方法不暴露。
- 支持同步、Future、FutureOr 返回值，以及 `void`、`Future<void>`、`FutureOr<void>`；void 方法成功时返回 `result: null`。JSON 校验、超时、异常隔离和观察回调仍由 BridgeDispatcher 执行。
- API 类和模块类须为非泛型类。继承的 BridgeMethod 注解会明确报生成错误，避免静默遗漏；需要在 API 类中直接声明路由方法。
- 生成阶段检查 handler 名称、重复 handler、空 key、类内重复 key、模块内同 handler 的 key 冲突和非法签名。运行时重复 handler 检查保留。

绑定对象支持 `registerInto(registry, dispatcherFactory: ...)` 统一安装，也支持 `createDispatcher(handlerName, dispatcherFactory: ...)` 创建单个端点；factory 每次应返回新的 Dispatcher，可在其中设置 `onCompleted`。业务页面继续负责 Registry 的 dispose。动态 handler 也使用注解模块，在按钮操作时通过生成绑定 registerInto 安装，通过 unregister 移除；条件启用的 smoke handler 同样由独立注解模块生成。

在使用注解的包中添加开发依赖 `build_runner` 和 `interpreter_web_bridge_generator`，在模块文件声明对应 `.g.dart` part 后运行：

```text
dart run build_runner build
```

仓库统一运行 `dart run tool/generate.dart`，依次生成本地化、interpretation 的 bridge 和 desktop 的依赖注入/路由代码。生成文件应随源码提交；不要手动修改 `.g.dart`。

当前系统、窗口、日志和 echo 接口已全部迁移到 `workspace_bridge.dart` 的注解类中。新增方法只需添加 BridgeMethod；新增 API 类还需加入模块的 apis 列表并在组合入口提供实例。`createWorkspaceBridge` 与 `createWorkspaceRegistry` 均使用同一套生成绑定。

内置 demo 的应用层入口为 `apps/desktop/lib/src/dev/demo_bridge.dart`：`DemoBridgeModule` 汇总上述共享 API，`DemoRuntimeApi` / `DemoRuntimeModule` 演示注解定义和动态安装，`DemoSmokeModule` / `DemoLifecycleModule` 保留编译开关控制的验证行为。`WorkspacePage` 将 demo 的注册表工厂和动态绑定传给 `InterpretationPage`，每个页面独立创建、销毁注册表。应用包显式依赖 bridge 生成器，统一生成脚本同时生成 `demo_bridge.g.dart`。

## 清理内容

移除 BridgeClient、独立的 Flutter→JS RPC 协议、JS register/receive、pending 请求、端点事件和 interpreter:event。新增 key/data 业务通过上述注解生成处理器注册；原生参数模式显式使用 registerRawCallback。callJsFunction 使用插件自带的异步脚本调用，不新增自建请求/响应协议。

## 验证

### assets 网页 demo

在 Flutter 工作台打开 `apps/desktop/assets/web/index.html`，页面就绪后可操作：

- 原生 `callHandler` 显示完整成功/失败响应；SDK 按钮显示解包结果或错误的 `code`、`message`。
- Ping 对比省略 data（默认 `{}`）、显式 `null`、数组、中文和嵌套对象。
- 多 handler 验证展示 `windowBridge`、`logBridge`、`echoBridge.invoke` 的调用及方法隔离。通过 Flutter 工具栏扩展按钮注册/移除 `runtimeBridge`，再点击调用动态 handler。
- Flutter 工具栏发送消息或计数时，网页独立显示 `receiveFlutter` 的 `{key, data}`。取消监听后显示和计数停止更新，开始监听后恢复；取消操作不影响独立的集成验证监听器。
- `window_demo.js` 实现窗口综合验证：检查置顶/取消置顶并恢复原状态，创建带中文和 null 参数的副窗口。创建返回不代表子网页就绪；可在子窗口点击“读取当前窗口创建参数”检查数据。验证创建的副窗口需手动关闭。

直接在普通浏览器打开页面没有 Flutter handler；页面会在 ready 超时后提示在 Flutter 工作台打开。

运行 dart run tool/check.dart。纯 Dart 测试覆盖 key/data 校验、命名 handler 隔离；JS 测试覆盖插件参数、Promise 返回值、事件与取消监听；桌面测试覆盖导航、错误后的旧 sender 失效。


2026-11-13：快捷键业务已提取为独立模块，生产入口、配置域隔离、文件保存和多语言错误提示说明见 [模块文档](../modules/shortcuts/README.md)。Debug 模拟测试继续独立，真实测试复用模块；早期 Debug 注册表数据不覆盖新文件配置。

## Web 驱动快捷键直接接口（2026-11-13）

新增 interpreterSetShortcuts raw handler，接收一个 {enabled,bindings:[{action,modifiers,keys}]} 对象，直接返回 {success:true} 或 {success:false,errors}，无 ok/result 包装。命中后通过 receiveFlutter 发送 {key:'interpreterShortcut',data:{action}}，action 使用当前有效绑定的原始值。此通路没有 ready/activate/complete 握手。注册实现位于 modules/shortcuts，App 组合入口安装；WebView 检查当前获准来源并维护文档 sender，导航和销毁时释放绑定。详见[模块说明](../modules/shortcuts/README.md)。
