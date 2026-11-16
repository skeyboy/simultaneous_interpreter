# 本地静态 Web 服务

## 依赖与模块

纯 Dart workspace package modules/web_server（interpreter_web_server），使用 shelf 和 shelf_static。LocalWebServer 负责目录校验、监听、端口重试、readiness、静态资源和可选 history 回退，不依赖 Flutter、WebView、Riverpod 或 get_it。PortStore 保存成功端口，WebStateStore 接受宿主提供的加密持久化回调。

宿主 DesktopRuntime 组合 WebView2 初始化与 LocalWebServer。服务启动后，将 index.html 的 HTTP URI 交给 WebView 传输模块，业务模块只使用原有 JS ↔ Flutter 协议，不感知 shelf。

```mermaid
flowchart LR
  Dev[开发页目录 / WEB_ROOT / 内置目录] --> Runtime[宿主 DesktopRuntime]
  Runtime --> Server[LocalWebServer: shelf + shelf_static]
  Server --> HTTP[localhost:历史端口或递增端口/interpreter]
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

优先级：开发页输入目录 > WEB_ROOT > 当前模式的内置业务资源。业务资源位于 exe 同目录下 data/flutter_assets/assets/web/debug 或 release；Debug 缺少业务资源时回退到原 assets/web demo，USE_BUNDLED_DEMO=true 可显式选 demo。Release/Profile 缺少业务资源时明确失败。发布仍须分发整个 runner/Release 目录。

主 engine 的 WebRuntimeHost 管理进程内服务；同一资源的业务副窗口通过原生 interpreter/web_runtime 通道获取同一实际 URI，不重复监听。Release 首次候选 8081，Debug 首次候选 18081，后续优先使用该 profile 保存的成功端口，仅遇占用递增；成功监听一直保留到应用退出。业务入口为 /interpreter，demo 和普通外部目录入口仍是 /index.html。

模块 API：
```dart
final server = LocalWebServer();
final origin = await server.start(directory: r'C:\web-demo');
final page = origin.resolve('index.html');
// 可选 port: 8080；默认 port: 0，由系统分配。
await server.stop();
```

目录要求存在且含 index.html。支持 HTML 相对 CSS/JS/图片、子目录默认文档、正确 MIME 和缺失资源 404。内置业务资源启用 history 回退：已知 Vue 路由的 GET/HEAD HTML 导航返回首页；缺失资源、API 与未知路径仍返回 404。不提供后端代理或服务端脚本执行。业务构建采用 history 路由与 Vite base=/，由宿主命令参数提供，不修改 Web 源码。

## 边界与生命周期

宿主服务使用 localhost，绑定 IPv4 127.0.0.1 和系统支持的 IPv6 ::1，不监听外部网卡。任何一侧冲突都释放本轮监听后递增；系统明确不支持 IPv6 时允许 IPv4-only，并校验 localhost readiness。底层 API 仍兼容默认 port:0、IPv4-only 用法。shelf_static 设置 serveFilesOutsidePath=false；响应设置 no-store 和 nosniff。WebView 顶层导航仅允许当前服务的 scheme/host/port。

关闭主窗口到托盘不会停止服务；恢复窗口使用同一服务和 JS 会话。关闭副窗口不停止共享服务；应用退出时主 engine 关闭其全部服务。stop 可重复调用，并发调用共享同一个完成结果；等待启动完成或取消并释放端口后返回。现有原生主窗口异常销毁会同时卸载副窗口，托盘重建主窗口时重新初始化运行时，不宣称存活副窗口能够无缝迁移。

业务 HTML 响应在首个 Web 模块前加入宿主 localStorage 兼容脚本，使用 Windows DPAPI 加密保存状态，端口变化时先恢复再执行模块。初始导航由宿主携带本轮随机会话参数，响应设置 HttpOnly/SameSite cookie，脚本在模块启动前清除地址栏中的内部参数；后续刷新由 cookie 识别会话。匿名 HTTP 请求不能读取包含状态的业务 HTML，readiness 标识与状态访问凭据分离。setItem/removeItem/clear 以同步请求按键提交变更，不等待退出才保存；写失败向调用方抛错，不默默丢失凭据。此兼容方式包含同步 I/O 成本，不迁移 IndexedDB，也不拦截 localStorage 属性赋值。远程 URL、demo、外部目录不会注入该脚本。Web 仓库本身不增加或修改文件。

构建使用方式见 [Web 内置资源构建](web-bundling.md)，完整设计见 [方案文档](web-assets-build-and-local-serving-plan.md)。

## 验证

```powershell
# workspace 根目录，统一验证包含服务测试
dart run tool/check.dart
# 或模块内单独验证
cd modules/web_server
dart test
```

已通过真实 HTTP 集成测试：指定临时目录的中文首页、CSS MIME、404、越界请求、无效目录、重复启动、多个服务不同端口，以及停止后重新绑定同一端口。HTTP 默认 demo 下已通过真实 WebView 的 JS 双向桥接、窗口创建参数传递和双窗口托盘隐藏/恢复回归。

