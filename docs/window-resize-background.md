# Windows 缩放露白排查与修复

## 代码中确认的问题

- Flutter 的 `ThemeData(brightness: Brightness.dark)` 只控制 Flutter 控件，不控制网页或 WebView2 的背景。
- 本地 Windows 插件在 `prepare()` 中把 `transparentBackground` 的判断写反：false 被设为透明，true 却保留 WebView2 默认白底；`setSettings()` 的逻辑则正常。因此不能简单把旧版本的所有露白都解释成“WebView 默认白底”。
- `AssetWebView` 未明确配置透明背景，也没有随网页主题同步的底色；错误覆盖层还固定为白色。
- 业务网页只改 body 的背景，没有同步根画布的背景与 `color-scheme`。`.html` 选择器也误写成了 class。
- 桌面页面高度使用 `calc(var(--vh) * 100)`，依赖 JS resize 回调写入新高度；连续放大时页面高度可能暂时落后于浏览器视口。

## 修复

1. 不修改 Windows 原生插件：Flutter 创建时传 false，随后在导航前通过现有 `setSettings(transparentBackground: true)` 接口应用透明背景，绕过已定位的初始化分支错误。运行时更新复用完整设置，保留上下文菜单和导航拦截配置。
2. Flutter 在 WebView 下方填满背景，初始采用外壳主题；文档开始时注入脚本，观察 body/html 的主题属性变化，将页面不透明背景同步到 Flutter。相同颜色不重复通知，不在 resize 时调用桥接。透明页面使用外壳底色。
3. 错误覆盖层沿用当前背景。
4. 文档开始时注入 CSS，将 Windows 网页的 `#contain.contain` 高度改为 CSS 视口高度；同步 body 的不透明背景到 html，并匹配 color-scheme。无需修改 Vue，移动端不注入该脚本。

Vue 和 Windows 原生文件均无本次改动；本地页面及远程 URL 均由 Flutter 注入生效，不需要重新发布 Web 资源。网页 CSP 若禁止内联样式，注入的 CSS 高度覆盖可能被阻止，Flutter 背景和透明设置仍有效。

## 验证

- `node tool/test_web_background.cjs`：DOM/桥接就绪顺序、深浅色切换、透明页面、body 替换、重复注入与相同颜色去重通过。
- Flutter WebView 会话回归增加透明配置、背景回传、非法颜色输入检查，通过。
- 现有连续缩放请求合并、点击交互与工作台构建次数回归通过。
- 修改的 Dart 文件静态分析通过。
- 纯 Flutter/JS 最终版本的 Windows ARM64 Debug 构建通过，验证目录为 `C:\si-resize-background-1116`。

这些检查验证了背景配置与布局修复，不等同于连续拖拽每一帧的截图验证。

## 滚动指示器主题

Flutter 的 ListView 和 SingleChildScrollView 通过桌面 ScrollBehavior 使用主题滚动条，原来已经使用深色默认值。本次在应用 ScrollbarTheme 中明确配置基于 ColorScheme.onSurface 的滑块闲置、悬停、拖动颜色，轨道默认透明，交互时仅覆盖低透明度颜色，不绘制亮色轨道边框。

WebView 原网页的全局 WebKit 滚动条样式仅覆盖 768px 以上窗口，滑块固定为 #999，没有统一处理 corner；部分组件还单独设置浅色轨道。运行时注入的样式现在覆盖任意宽度及嵌套滚动容器，滑块颜色跟随页面背景推导的深浅主题，track、track-piece、corner 均透明，让每个列表或面板自身背景透出。Chromium 使用 scrollbar-color:auto，确保 WebKit 样式以及网页原有的 display:none/零宽度隐藏规则仍有效；标准 scrollbar-width:none 也保留。使用原生细滚动条的组件通过 color-scheme 跟随主题。高对比度模式交由系统处理。

仍然只修改 Flutter 与注入脚本，不修改 Vue、Web 或 Windows 原生源码。样式针对主文档普通 DOM 的原生滚动条，不控制 iframe、封闭 Shadow DOM 或网页用普通元素自行绘制的模拟滚动条。

`node tool/test_web_scrollbar.cjs` 使用真实 Headless Edge 验证 560/1000px 宽度、主/嵌套滚动容器、深浅色切换、后加载页面 CSS、标准及 WebKit 隐藏规则、横纵溢出和强制颜色模式；测试通过。文档开始阶段 html 尚不存在的注入时序也包含在该浏览器测试中。
