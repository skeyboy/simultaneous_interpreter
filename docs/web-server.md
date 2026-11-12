# 本地静态 Web 服务

## 依赖与模块

新增纯 Dart workspace package modules/web_server（interpreter_web_server），使用 shelf: ^1.4.3 和 shelf_static: ^1.2.0。LocalWebServer 只负责目录校验、静态资源请求和 HttpServer 生命周期，不依赖 Flutter、WebView、Riverpod 或 get_it。

宿主 DesktopRuntime 组合 WebView2 初始化与 LocalWebServer。服务启动后，将 index.html 的 HTTP URI 交给 WebView 传输模块，业务模块只使用原有 JS ↔ Flutter 协议，不感知 shelf。

```mermaid
flowchart LR
  Dev[开发页目录 / WEB_ROOT / 内置目录] --> Runtime[宿主 DesktopRuntime]
  Runtime --> Server[LocalWebServer: shelf + shelf_static]
  Server --> HTTP[127.0.0.1:随机端口/index.html]
  HTTP --> WebView[WebView]
  WebView --> Bridge[原有双向桥接]
```

## 使用

普通 Debug 启动后，在开发前置页输入包含 index.html 的目录，点击“启动服务并进入应用”。留空使用内置 demo；错误目录会在开发页提示，可修改后重试。初始化和端口绑定在点击之后发生。无需填写端口或手动拼接 file URL。

如果已有 Web 服务，也可输入“网页 URL”，例如 `http://localhost:5173/app?lang=zh#home` 或 `https://example.com`，点击“加载网页”或在输入框内按回车。此入口只初始化 WebView2 并设置页面地址，不启动 shelf 服务，也不读取 `WEB_ROOT`。输入必须为带主机的完整 HTTP/HTTPS URL，不接受账号密码、空白字符或无效端口；初始化期间两个启动入口均禁用，失败后保留输入供重试。网页加载或 HTTP 错误由业务页现有的加载失败提示展示。

URL 模式沿用现有桥接和同源导航规则：允许相同 scheme/host/port 下的页面跳转，其他源的跳转会被取消（包括跨源重定向）；需要原生能力的页面须自行加载桥接 SDK。

也可配置编译参数：
```powershell
flutter run -d windows --dart-define=WEB_ROOT=C:/web-demo
# 自动进入指定目录，适合调试脚本：
flutter run -d windows --dart-define=SKIP_DEV_PAGE=true --dart-define=WEB_ROOT=C:/web-demo
```

优先级：开发页输入目录 > WEB_ROOT > exe 同目录下 data/flutter_assets/assets/web。Release/Profile 不显示开发页，也通过此静态服务加载默认打包目录。发布仍须分发整个 runner/Release 目录；不设置 WEB_ROOT 时无需源码绝对路径。每个窗口/engine 启动自己的随机端口服务，避免端口冲突。

模块 API：
```dart
final server = LocalWebServer();
final origin = await server.start(directory: r'C:\web-demo');
final page = origin.resolve('index.html');
// 可选 port: 8080；默认 port: 0，由系统分配。
await server.stop();
```

目录要求存在且含 index.html。支持 HTML 相对 CSS/JS/图片、子目录默认文档、正确 MIME 和缺失资源 404；不提供 SPA history 回退、后端接口代理或脚本执行。HTML 若需要原生桥接，应自行加载 bridge.js 并使用 window.interpreter，服务不会向用户 HTML 自动注入业务 SDK。

## 边界与生命周期

服务仅绑定 IPv4 127.0.0.1，不监听外部网卡。shelf_static 设置 serveFilesOutsidePath=false；响应设置 no-store 和 nosniff，便于本地文件调试。WebView 顶层导航仅允许当前服务的 scheme/host/port，拒绝其他 origin。请指定实际网页目录，服务会读取该目录内的静态资源。

关闭主窗口到托盘不会停止服务；恢复窗口使用同一服务和 JS 会话。关闭副窗口会停止它自己的服务；托盘退出卸载各窗口 UI 后关闭相应 HTTP 监听，再结束 engine。stop 可重复调用，并发调用共享同一个完成结果，所有调用方都在端口释放后继续；启动中再次 start 会拒绝，stop 会等待正在进行的绑定完成后释放端口。启动失败后仍可停止并重试启动。

## 验证

```powershell
# workspace 根目录，统一验证包含服务测试
dart run tool/check.dart
# 或模块内单独验证
cd modules/web_server
dart test
```

已通过真实 HTTP 集成测试：指定临时目录的中文首页、CSS MIME、404、越界请求、无效目录、重复启动、多个服务不同端口，以及停止后重新绑定同一端口。HTTP 默认 demo 下已通过真实 WebView 的 JS 双向桥接、窗口创建参数传递和双窗口托盘隐藏/恢复回归。

