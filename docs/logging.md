# 日志模块与独立查看窗口

## 架构

modules/logging 提供 AppLogger、LogTransport 和 LogViewerPage。logging.dart 仅导出纯 Dart 日志接口，interpreter_logging.dart 额外导出 Flutter 查看页。宿主 NativeLogTransport 使用 interpreter/windows 平台通道将各 engine 的日志汇总到主窗口对象的有界进程缓冲区。

```mermaid
flowchart LR
  Sources[启动 / 窗口操作 / RPC / Flutter 错误 / JS log.write] --> Logger[AppLogger: 结构化快照 / 有界写队列]
  Logger --> Transport[宿主 NativeLogTransport]
  Transport --> Broker[原生进程日志缓冲: 最近 1000 条]
  Broker --> Viewer[独立 Flutter 日志窗口: 按序号增量读取]
```

每条日志包含 UTC 时间、debug/info/warning/error 级别、来源、消息、可选 JSON 数据、异常和堆栈。原生 broker 追加全局递增 sequence 和实际发出窗口 ID，便于跨窗口排查。单窗口写入串行化，等待队列最多 1000 条；超限计入 droppedWrites，传输失败计入 failedWrites，不向业务抛出 sink 错误。各字段长度受限，原生历史最多保留 1000 条。

## Dart / JS 使用

```dart
final logger = AppLogger.instance;
logger.info('会话启动', source: 'session', data: {'items': [1, null]});
logger.warning('未找到缓存', source: 'session');
logger.error('初始化失败', source: 'session', error: error, stackTrace: stack);
await logger.flush();
```

```javascript
const log = interpreter.createClient('logBridge');
await log.call('log.write', {level:'info', message:'网页日志', data:{items:[null,'中文']}});
await interpreter.createClient('windowBridge').call('window.openLogs');
// 旧默认通道也兼容：interpreter.call('window.openLogs')。
```

启动、服务器就绪、窗口调用、RPC 端点/方法/成功状态/耗时已接入。FlutterError 和 PlatformDispatcher 未处理错误会记录异常/堆栈，并保留原错误处理。RPC 元数据日志不自动记录业务 params，窗口上下文日志会排除初始 data；业务可自行选择显式写入的数据。

## 查看入口与行为

WebView 的 `onConsoleMessage` 自动接入同一日志链路，无需网页调用 `log.write`。
例如 `"App vue onMounted first" true` 会作为消息正文显示在查看日志页，来源为
`webview.console`。DEBUG 对应 debug，LOG/TIP 对应 info，WARNING 对应 warning，
ERROR 对应 error。详细数据包含 WebView ID 和原始 consoleLevel，窗口 ID 仍由
原生日志 broker 标注。回调从 WebView 创建后即生效，不依赖网页桥接就绪；Debug
和 Release 均会收集，沿用现有队列、长度和历史容量限制。

在“查看日志”中搜索 `webview.console` 可筛选网页控制台消息，也可以按消息文字、
WebView ID 或日志级别查询；打开窗口之前产生的消息仍可从本次运行的历史中读取。
此处记录的是网页控制台内容，不包含插件自身的调试输出前缀。

开发启动页和业务工具栏均有“查看日志”，网页也有对应按钮。window.openLogs 使用进程内单例日志窗口：已打开则唤回同一 HWND；关闭后可重开，读取本次运行保留的历史。它不显示开发前置页、不启动 WebView/HTTP 服务，也不消耗 8 个业务副窗口的配额。

查看页每 500ms 按 sequence 增量读取，最新日志在前。支持全文搜索（消息、来源、窗口 ID、详细数据等）、按级别筛选、暂停/继续、选择复制文本和清空当前显示。清空显示只更新当前窗口的显示截点，不删除进程历史、不影响其他窗口写日志；重开后可看到尚未被容量淘汰的历史。

空轮询不触发页面重建；暂停时不应用正在返回的读取结果，继续后从最后已显示序号重新读取，避免暂停期间界面变化或遗漏日志。搜索词每次构建只规范化一次，减少最多 1000 条记录筛选时的重复操作。

缓存与筛选规则由纯 Dart LogBuffer 组件统一管理。记录进入缓存时生成搜索索引并保存不可变行快照；重复 sequence 不再次入库。清空显示释放当前缓存并保留增量游标，新日志仍正常出现。页面只绑定轮询、暂停和搜索控件，不再自行维护缓存和显示截点。

主窗口关闭到托盘不影响日志窗口显示；关闭日志窗口不影响其他业务窗口。托盘“退出应用”仍统一关闭全部窗口和服务。

当前日志保存在进程内，进程退出后清除，不自动写磁盘。将来需要持久化时可通过 LogTransport 增加文件实现，不让业务或 UI 直接读写日志文件。

## 验证

日志核心/查看页测试覆盖序列化快照、顺序、传输失败隔离、队列容量、增量读取、筛选、清空显示及新日志继续到达。Windows 实机检查覆盖主窗口日志在另一个 engine 中可读、真实窗口 ID 标注、重复打开复用同一个日志窗口、与托盘保持独立，以及全应用退出码 0。

`apps/desktop/test/webview_console_logging_test.dart` 通过模拟平台通道发送真实格式的
`onConsoleMessage` 回调，覆盖五种级别、正文和 WebView ID、桥接就绪前收集、
NativeLogTransport 写入/读取、查看页实时显示、搜索及重开后的历史读取。

详见 [统一验证](validation.md) 与 [多 handler 桥接](bridge.md)。
