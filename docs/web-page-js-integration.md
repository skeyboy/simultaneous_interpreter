# URL 网页 JS 交互与框架接口

2026-11-10 读取 `http://192.168.0.15:8081/interpreter` 当前提供的 Vite 源码，主要入口为 [`useAndroid.ts`](http://192.168.0.15:8081/src/hooks/useAndroid.ts)、[`App.vue`](http://192.168.0.15:8081/src/App.vue) 和 [`useInterpreterAudio.ts`](http://192.168.0.15:8081/src/view/interpreter/hooks/useInterpreterAudio.ts)。下表记录代码中的交互方式，具体业务能力后续分别实现；函数存在不代表当前路由会执行全部调用。

| 方向 | 网页现有方式 | 基础框架接入 |
| --- | --- | --- |
| JS → Flutter | `window.flutter_inappwebview.callHandler(name, ...args)` | `registry.registerRawCallback(name, callback)` |
| JS → Flutter | `callHandler(name, {key, data})` | 保留现有 `register` / 注解模块 / `registerCallback` |
| Flutter → JS 消息 | 监听 `receiveFlutter`，读取 `event.detail.key/data` | 保留 `session.sendToJs(key: ..., data: ...)` |
| Flutter → JS 全局函数 | 宿主执行 `window.MicDriverData(...)` 等函数 | `session.callJsFunction(name, arguments: [...])` |

## 原生参数模式

网页模块中能看到以下调用约定。它们仅作为后续接入清单，当前框架没有安装这些业务 handler。

| handler | JS 参数 | 代码中的用途 |
| --- | --- | --- |
| `getFlutterVersion` | 无参数 | 请求宿主版本；页面等待 `version` 消息 |
| `domainChange` | 域名字符串 | 初始化或服务切换时通知宿主 |
| `setStatusBarColor` | `"dark"` / `"light"` | 同步主题 |
| `changeLang` | 语言字符串 | 通知语言切换 |
| `audioAction` | `{action, ...}` | `getMicList`、`getOutMicList`、`changeDevice` |
| `gotoPnutsHome` | URL 字符串 | 请求打开外部页面 |
| `downloadRoomMessage` | 文件内容或 Data URL、文件名两个参数 | 请求文件下载 |
| `exitApp` | 无参数 | 请求退出 |
| `appUpdate` | `{url, key}` | 请求更新 |
| `payment` / `apple/payment` | 业务对象 | 请求支付 |

2026-11-17 复核本地 Web Android 更新源码：`appUpdate` 的 `key` 为 `latestVersion`（目标版本），`apkDownloadProgress.data.progress` 按 0～100 百分比消费；`getFlutterVersion` 对应 `version` 事件的 `{version,build,channel}`。Windows 宿主已通过 [更新模块](../packages/app_update/README.md) 注册这两个 handler，下载校验完成后自动安装并重启，并回传状态事件。当前默认直接接受 `{url,key}`，无需签名配置；文件类型在下载完成、进入安装阶段时检查；原 Web 更新弹窗仍需按能力接入 Windows 分支。详细设计见 [应用更新方案](app-update-plan.md)。

## 已接入的同传窗口指令

工作台会注册以下两个原生参数 handler，无需 `{key, data}` 包装。作用域为发起调用的当前窗口，返回 Promise，成功结果为当前原生窗口状态；无效参数或原生操作失败时 reject。

```js
await window.flutter_inappwebview.callHandler('interpreterSetPinned', true);
await window.flutter_inappwebview.callHandler('interpreterSetPinned', false);
await window.flutter_inappwebview.callHandler('interpreterSetWindowSize', {
  width: 360, height: 360, mode: 'floating'
});
await window.flutter_inappwebview.callHandler('interpreterSetWindowSize', {
  width: 1100, height: 720, mode: 'normal'
});
```

`interpreterSetPinned` 严格接收一个 boolean，设置当前窗口的实际置顶状态，在两种模式均可使用。

`interpreterSetWindowSize` 接收一个对象，`mode`、`width`、`height`、`resizable`、`x`、`y` 均可省略。未知字段、显式 null、非法类型及越界尺寸会被拒绝，窗口不变。此 JS 接口的宽高为网页视口逻辑像素，对应 window.innerWidth/innerHeight；不包含 Windows 标题栏、边框及 Flutter 顶部工具栏/底部状态区。宿主动态测量占用空间后转换为原生客户区尺寸，避免往返切换反复扣除高度。提供的尺寸必须为整数：floating 最小 160×120，normal 最小 320×120，最大 4096×2160；省略 mode 时按当前原生模式校验。

| 传入参数 | 行为 |
| --- | --- |
| `{}` | 不改变窗口，返回当前状态 |
| `{mode:'floating'}` | 保存最新 normal 位置、尺寸、最大化状态和样式；进入悬浮，默认置顶且禁止边缘缩放，保留原客户区尺寸，定位到当前显示器工作区右上角，顶部及右侧各留 24 个逻辑像素间距；显式 x/y 优先 |
| `{width:360}` / `{height:360}` | 保持当前模式，只改指定维度，未传维度和置顶状态保持不变 |
| `{mode:'normal'}` | 从 floating 切回时恢复已保存的普通窗口位置、尺寸、最大化、系统按钮、边框及原置顶状态；已经 normal 则不变 |
| `{mode:'normal',width:900}` | 先恢复 normal，再修改宽度，高度使用保存的普通窗口高度；显式尺寸请求会退出最大化以应用尺寸 |
| `{mode:'normal',x:200}` | 恢复 normal 缓存后仅覆盖横坐标，纵坐标及尺寸使用缓存；显式位置会退出最大化 |
| `{x:200,y:120}` | 保持当前模式，仅移动窗口；省略某个坐标轴则保留该轴位置 |
| `{resizable:false}` | 仅在 floating 禁用边缘缩放；normal 强制允许缩放，忽略 false，不改变几何状态 |
| `{resizable:true}` | 重新允许边缘缩放；省略该字段则保持当前策略（首次进入 floating 默认禁止） |

- x/y 为窗口外框左上角的虚拟桌面物理像素整数，范围 -32768～32767，支持副屏负坐标；宽高仍为客户区逻辑像素。超出显示器可用区域时调整到最近工作区，窗口过大时优先保持左上角可见。
- 首次进入 floating 才自动定位右上角；已处于 floating 时调整尺寸不会重新锚定，也不覆盖 normal 快照。只传 mode 返回 normal 使用 WINDOWPLACEMENT 还原；同时传 x/y/宽高时仅覆盖提供的字段。
- 主窗口首次启动在鼠标所在显示器工作区内水平居中，纵向取剩余空间的 40%；默认尺寸超出工作区时缩小以保留 24 逻辑像素边距。定位在首次显示前完成，副窗口和托盘唤回保留其既有位置。
- 置顶与缩放能力独立；`interpreterSetPinned(true/false)` 不会禁用缩放。已经 floating 时的部分更新不会重置用户选择的置顶状态。
- floating 隐藏 Windows 标题栏、系统按钮、Flutter 工具栏及底部调试信息。重复 floating 调整不会覆盖 normal 快照。只传 mode 返回 normal 会恢复原生操作状态；normal 强制具备标题栏、系统菜单、缩放边框和最大化/最小化/关闭操作；忽略传入的 resizable:false，此参数仅控制 floating。
- 同一个 WebView 与 JS 文档保留，不因切换模式重新加载。普通窗口快照仅保存于该窗口生命周期，不跨应用重启持久化。WINDOWPLACEMENT 恢复由 Windows 处理显示器可用性变化。

此 JS 方法返回额外的 `viewportWidth/viewportHeight`（实际网页视口）；`clientWidth/clientHeight` 仍表示整个原生客户区，normal 下可能包含 Flutter 工具栏和状态区，不能混作网页尺寸。窗口状态还包括 `mode`、`titleBarVisible`、`resizable`。现有 width/height/x/y 仍为原生外框的物理像素。

## 页面及 Flutter 背景拖动

两种模式均支持按住鼠标左键，从普通内容或空白区域拖动窗口；移动不足 6 像素不启动拖动。宿主为顶层网页注入监听，无需网页主动调用拖动 handler。按钮、链接、输入框、滑块、可编辑内容及可滚动区域保留原交互；自定义控件可添加 `data-no-window-drag`。滚轮行为不变，右键和触摸不会启动鼠标拖动。

Flutter 界面的普通背景也可拖动，控件、滚动视口和 WebView 区域排除，由网页自身的 DOM 检测处理 WebView。拖动使用 Win32 原生移动循环，在当前鼠标按住期间启动，不通过高频 JS 坐标消息调整位置。

验证：`node tool/test_window_drag.cjs` 覆盖网页拖动判定。原生集成验证使用内置网页，在本地磁盘编译 `flutter build windows --debug --dart-define=SKIP_DEV_PAGE=true --dart-define=WINDOW_PRESENTATION_SMOKE_TEST=true`（apps/desktop 内），再运行 `tool/test_windows_presentation.ps1 -Workspace C:\si`；测试通过真实 JS 调用验证反复切换、客户区/网页视口尺寸、置顶恢复、标题栏和缩放边框及文档保留。默认构建不会运行此测试。

原生参数 handler 的函数签名为 `FutureOr<Object?> Function(List<Object?> arguments)`。参数数量、顺序及 JSON 类型会保留；JSON 字符串保持字符串，不自动解析。支持异步返回，返回原始 JSON 值或 null，不添加 `{ok, result}` 包装。异常使插件的 JS Promise reject；执行超时为 15 秒。

```dart
// 通用示例；具体业务在各自模块注册。
registry.registerRawCallback('example/raw', (arguments) async {
  return {'received': arguments};
});
```

```js
// 在 flutterInAppWebViewPlatformReady 后调用。
const result = await window.flutter_inappwebview.callHandler(
  'example/raw', {text: '中文'}, null, 'demo.txt'
);
// result === {received: [{text: '中文'}, null, 'demo.txt']}
```

同一个 Registry 中，两种模式共用名称空间、名称校验器、注册/解绑通知和销毁生命周期。同名注册会拒绝，不按参数形状猜测协议。原生参数 handler 额外允许 `/`，可表达网页已有的 `apple/payment` 名称。使用 `registry.contains(name)` 判断任意模式是否注册；`registry[name]` 仅查询 key/data Dispatcher。

`registerCallback` 保持原语义：它仍要求 `{key: 'invoke', data: ...}`，不能替代 `registerRawCallback`。原生参数 handler 暂由宿主显式注册，不纳入现有 key/data 注解生成规则。

## Flutter 向网页发消息

网页的 `addFlutterListener(key, callback)` 与 `useFlutterListener` 都监听同一个 `receiveFlutter` 事件。代码中包含 `version`、`login`、`alipayPaymentResult`、`appLifecycleState`、`rechargeSuccess`、`apkDownloadProgress` 等业务 key；这里只记录约定。

```dart
await session.sendToJs(key: 'example.updated', data: {'value': 1});
```

```js
const listener = event => {
  const {key, data} = event.detail;
  if (key === 'example.updated') console.log(data);
};
window.addEventListener('receiveFlutter', listener);
// 组件卸载时移除监听。
window.removeEventListener('receiveFlutter', listener);
```

发送结果表示脚本执行结果，不代表网页业务完成，也不等待事件监听器的异步处理。

## Flutter 调用网页全局函数

App.vue 定义 `window.MicDriverData(array)`、`window.MicDriverOutData(array)` 接收宿主设备信息。同传音频 hook 还定义 `window.processAudioData(data)`，其当前处理分支限定为 Mac。它们是网页函数约定，框架不提供对应的设备枚举或音频采集业务。

```dart
final result = await session.callJsFunction(
  'example.update',
  arguments: [
    {'text': '中文'},
    null,
  ],
);
```

函数路径支持 `example.update`、`window.example.update` 等标识符路径，不接受 JS 表达式。参数通过插件 arguments 传递，保留 JSON 值；调用保留所属对象作为 `this`，等待 Promise 完成并返回结果。目标不存在或执行抛错时，Future 失败。导航、加载失败、销毁后，旧 session 的事件发送及函数调用都拒绝执行；调用方须使用最新 session。

## 当前接入范围

此次只补充上述通用通信接口、传输绑定、测试和文档。平台识别、插件就绪时机、设备权限、音频采集、版本信息、下载、支付与更新等业务逻辑后续单独处理。页面还包含 Electron 的 `window.ipcRenderer`、Mac 的 `window.webkit.messageHandlers` 分支，它们不是 flutter_inappwebview 的接口，此次不模拟或注入。

网页中的 `wrapCallHandler` 定义会把对象转为 JSON 字符串，且没有返回底层 Promise；当前读取的 App.vue 未调用它。基础框架不覆盖网页的 callHandler，也不自动启用此包装。

## JS 切换应用语言：changeLang

应用启动时使用设备默认语言，目前支持英文、简体中文、繁体中文、日语、韩语、法语、德语、西班牙语和俄语；其他设备语言回退为英文。手动切换只影响当前 Flutter 引擎/窗口，本次运行有效，不跨重启保存，内置 Web 示例通过 `locale.changed` 消息同步当前语言；外部网页需自行处理该消息并翻译自身文字。

```js
await interpreter.ready();
// 原生 handler 的参数列表为 ['en']，读取第一项
await window.flutter_inappwebview.callHandler('changeLang', 'en');
// 也支持显式传入语言数组
await window.flutter_inappwebview.callHandler('changeLang', ['zh-CN']);
// 返回 {lang: 'zh-CN', followDevice: false}
await window.flutter_inappwebview.callHandler('changeLang', ['system']);
// 恢复设备默认语言，followDevice: true

// key/data 方式的 data 同样使用数组
await interpreter.call('changeLang', ['en']);
```

读取语言数组的第一项，忽略后续项。访问第一项前先检查数组非空、首项为字符串；空数组、null、非法类型或不支持的语言报错并保留当前语言，不跳过无效首项去读取后续项。支持 `en`、`zh-CN`、`zh-TW`、`ja`、`ko`、`fr`、`de`、`es`、`ru` 及常用地区代码（如 `en-US`、`fr-CA`），兼容下划线写法和 `zh-Hans` / `zh-Hant`，大小写不敏感；`system` 恢复跟随设备，统一返回实际应用的 `lang`（如 zh-CN、zh-TW、ja）与 `followDevice`。key/data 方式返回标准 `{ok,result/error}`，直接 handler 的失败通过原生 Promise 报错。

### 从悬浮完整恢复普通窗口

```js
await window.flutter_inappwebview.callHandler('interpreterSetWindowSize', {mode: 'normal'});
```

只需要 mode，无需重传宽高、坐标和 resizable。未传几何参数时使用进入 floating 前的缓存；显式传入的 width/height/x/y 仍会在恢复后覆盖对应字段，故不要将悬浮窗口的尺寸无意带回。省略 mode（例如 {} 或仅 width）表示保留当前模式，不表示返回 normal；完全不传对象或传 null 会报参数错误。即使业务端返回 normal 时仍携带 resizable:false，宿主也强制恢复标准普通窗口操作。demo 的“恢复普通窗口（使用缓存）”按钮不使用表单中残留的悬浮尺寸。

normal 的客户区最小高度为120逻辑像素，允许例如 `{width:933,height:210,mode:'normal'}`。进入 floating 前原生主动获取 WINDOWPLACEMENT、外框矩形、客户区尺寸和 DPI；这些信息仅在 normal → floating 时更新。返回 normal 优先用 WINDOWPLACEMENT，失败时使用独立几何快照兜底，再覆盖显式传入的字段。应用日志会记录 `interpreterSetWindowSize applied`（实际状态）或 `rejected`（请求和原因）；WebView 的 calling/using 日志仅表示收到请求。

## Windows Flutter 环境标记

Windows 宿主通过 initialUserScripts 在 AT_DOCUMENT_START 注入以下页面全局变量，URL 网页与内置页面共用同一路径，刷新及导航创建新文档时重新注入，无需等待桥接就绪或 onLoadStop：

```js
window.__IS_WINDOWS_FLUTTER__ === true
window.IS_WINDOWS_FLUTTER === true
```

两者为相同环境标记的兼容名称；非 Windows 平台不注入。标记不依赖窗口拖动功能是否启用。

宿主还会在页面加载完成及有效麦克风权限请求显示弹窗前，读取 `localStorage.getItem('recordinginitData')`，解析其中的 `setlocale` 作为 Web 已保存的界面语言。该读取沿用 pnuts-app 的流程，不依赖 Web 主动调用 changeLang。缺失或不可用的设置保留当前宿主语言。
