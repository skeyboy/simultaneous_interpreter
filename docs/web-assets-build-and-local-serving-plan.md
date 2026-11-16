# Web 内置资源构建与本地服务加载方案

日期：2026-11-13

状态：方案已进入实施，实际用法和实现差异见 [构建说明](web-bundling.md) 与 [本地服务](web-server.md)。下文保留原设计约定。
适用范围：当前 Flutter Windows 宿主与 Vue/Vite Web 项目；后续其他桌面平台复用构建约定和纯 Dart 服务能力。

## 1. 目标与结论

Web 项目通过 Git submodule 引用。应用构建时按指定分支获取 Web 源码，执行 npm 构建，将产物放入应用 assets，启动时由本地静态服务提供页面。最终加载形式为：

```text
http://localhost:8081/interpreter
```

8081 是首次启动的默认候选端口，不是固定端口。应用记住最近成功启动的端口，下次优先绑定该端口，仅在冲突时递增尝试。成功监听后持续持有 socket，直到应用显式退出。

核心决策：

1. 端口策略改为“历史成功端口优先 → 首次默认 8081 → 冲突递增 → 成功后记录”。
2. 使用 Vue history 路由，静态服务支持 `/interpreter` 直达及刷新。
3. 同一进程、同一资源实例的业务窗口共享一个服务和 origin，不再每个 engine 为同一业务资源分别抢端口。
4. Debug、Release 在构建输出、assets、最终安装包、端口记录及用户数据上隔离。
5. Release 正常打包必须执行 Web 构建；失败停止发布，不回退到旧资源继续打包。
6. 分支用于自动选取代码，每次构建固定实际 Web SHA；双架构使用同一份 Web 产物。

“保留端口”不表示退出后继续占用系统端口：运行时保留监听，退出后只保存端口号。下次启动仍需重新绑定。

## 2. 当前工程情况

| 位置 | 已有能力 | 本方案需要补充 |
| --- | --- | --- |
| `modules/web_server/lib/src/local_web_server.dart` | shelf 静态服务、IPv4 loopback、start/stop、资源路径校验 | 端口重试、history fallback、可验证的 readiness |
| `apps/desktop/lib/src/desktop_runtime.dart` | 初始化 WebView、启动服务、设置 contentUri | 加载 `/interpreter`、资源身份、服务共享接入 |
| `apps/desktop/pubspec.yaml` | 声明 `assets/web/` | 按模式选择资源，并递归声明产物目录 |
| `tool/package_windows.ps1` | Flutter Release、安装器、便携包 | Web 同步、npm 构建、资源替换和产物一致性校验 |
| `tool/prepare_windows_debug.ps1` | 将共享盘源码复制到本地工作区 | 明确 Git 同步边界，避免携带失效的 submodule `.git` 指针和 npm 缓存 |
| `.github/workflows/windows.yml` | x64、ARM64、universal 构建 | Web 只解析和构建一次，架构任务复用 artifact |
| Web `src/router/router.ts` | 已有 `/interpreter` 和 history/hash 切换 | 桌面构建明确使用 history 模式 |

当前每个 engine 独立启动随机端口，默认加载 `index.html`，不提供 history fallback；不能直接视为已满足本方案。旧文档 `web-server.md` 描述的是现状，实施后需要同步更新。

## 3. 端口选择、持有与持久化

### 3.1 选择规则

建议业务 Release 的首次候选为 8081，Debug 的首次候选为 18081。两者都可以继续递增，因此初始值只是降低相互冲突的概率。

优先级：当前资源实例有效的历史成功端口 > 当前模式默认端口。

```text
读取当前 profile 的端口记录
    ↓
校验记录；缺失、损坏或越界则使用默认候选
    ↓
直接绑定候选端口并保留监听
    ├─ 地址已占用：释放本轮部分绑定，端口 + 1 后重试
    ├─ 其他错误：清理本轮监听，返回明确错误
    └─ 成功：本地 readiness 校验
                  ↓
             原子保存成功端口
                  ↓
             发布实际 origin，WebView 加载 /interpreter
```

约定如下：

- 不使用“先扫描空闲端口、关闭探测 socket、再启动服务”的流程，直接绑定，避免竞争窗口。
- 候选范围限定为 1024～65535。到达上限后从 1024 继续；每个候选最多尝试一次，并跳过明确不支持的浏览器限制端口。
- 仅将可识别的地址占用错误作为换端口条件，例如 Windows 的 WSAEADDRINUSE；其他平台使用相应错误分类，不依赖异常字符串匹配。
- Windows 保留端口等导致的拒绝绑定不能一律当成占用；应明确报错，后续可另加经验证的平台分类。
- 提供启动取消与总时限，例如 30 秒；区间耗尽或超时后提示重试，不无限挂起。超时后尚未完成的绑定若成功，必须立即关闭，不能留下后台监听。
- 服务启动失败时不覆盖历史成功端口。
- 换到新端口成功后，下次直接优先尝试新端口，不再每次从 8081 扫描。
- 不通过 HTTP 200 判断已有端口“属于本应用”；其他服务响应正常也不能被复用。
- 端口状态写入失败时可以继续使用已启动服务，但必须记录警告；此时不能声称新端口已持久化。

示例：首次 8081 成功 → 记录 8081；下次 8081 冲突、8082 冲突、8083 成功 → 记录 8083；再次启动优先 8083。

### 3.2 localhost 与监听地址

默认 canonical origin 使用 `http://localhost:<port>`，各处统一使用该主机名，不在 `localhost` 与 `127.0.0.1` 之间切换，避免生成不同 origin。

因为 localhost 可能解析到 IPv4 或 IPv6，服务应在系统支持时分别监听 `127.0.0.1` 和 `::1` 的同一端口，均仅允许 loopback：

- 同一候选的必要监听全部成功后才发布服务；部分成功、另一监听冲突时，关闭本轮所有监听，再尝试下一端口。
- IPv6 被系统明确禁用时可以进入 IPv4-only 模式，并在加载前验证 localhost readiness；其他 IPv6 错误不能静默忽略。
- readiness 使用本轮随机标识校验响应，并验证适用的 loopback 监听及最终 canonical URL，防止误连其他进程。
- 若目标环境需要强制 IPv4，可明确配置 canonical host 为 `127.0.0.1`，并使用独立数据身份；不能运行中悄悄切换主机名。
- 不绑定 `0.0.0.0` 或 `::`，不向局域网开放。

readiness 只表示服务和资源就绪；WebView 桥接 ready、前端初始化完成是后续独立状态。

### 3.3 端口记录

建议保存到当前用户应用支持目录，而非安装目录：

```text
%LOCALAPPDATA%/SimultaneousInterpreter/runtime/<profile>/web-server.json
```

示例：

```json
{
  "schemaVersion": 1,
  "profile": "release:production:interpreter",
  "host": "localhost",
  "lastSuccessfulPort": 8083,
  "updatedAtUtc": "2026-11-13T00:00:00Z"
}
```

profile 由稳定应用标识、应用构建模式、业务环境和资源身份组成，不包含应用版本号、Web SHA、安装路径或 HWND。升级后继续优先复用同一端口。显式外部调试目录使用单独 profile，不覆盖内置业务资源记录。

采用临时文件写入再替换，维护 schemaVersion；损坏文件保留用于诊断，并退回默认候选。profile 对应的进程互斥锁覆盖“读配置 → 绑定 → 写配置”，避免多个同 profile 进程竞争记录。

## 4. 多窗口和生命周期

### 4.1 服务共享

现有实现是每个 engine 一个服务。若直接为所有窗口增加同一个持久化端口文件，会出现副窗口递增端口、反复覆盖记录、业务窗口不同源等问题。

建议增加进程内 `WebRuntimeCoordinator`：Windows 原生层保存资源实例注册、owner engine 和已就绪 URI；Dart owner engine 实际运行 shelf。副 engine 通过原生 MethodChannel 获取同一 URI，不自行绑定业务端口。

```mermaid
flowchart LR
    Owner[服务 owner engine] --> Server[LocalWebServer]
    Server --> URL[localhost:已绑定端口/interpreter]
    Owner --> Coordinator[原生进程内协调器]
    Coordinator --> Main[主窗口 WebView]
    Coordinator --> Child[业务副窗口 WebView]
```

相同资源实例共享 origin，各 WebView 保留独立桥接会话和窗口上下文。WebView 使用相同业务 profile 的持久化用户数据目录，Debug/Release 分离。Web 本身若使用 BroadcastChannel、storage 事件或共享 localStorage，需验证多窗口语义；需要独立的数据按业务会话标识隔离。

Debug 可同时打开其他目录或外部 URL；它们是独立资源实例，不能把已有业务服务的根目录改掉。远程 URL 模式不占用业务本地端口，也不覆盖本地端口记录。

### 4.2 生命周期和多进程

- 同 profile 默认单实例运行；第二次启动唤回已有主窗口，不再启动另一个业务服务。Debug 和 Release 使用不同互斥身份。
- 主窗口关闭到托盘：保持 owner engine、HTTP 监听及会话。
- 关闭业务副窗口：仅关闭该窗口和会话，不停止共享服务。
- 日志窗口：维持现有不启动业务 Web 的行为。
- 主窗口 UI 重建：优先保留服务 owner；不能把服务所有权绑定到短生命周期页面组件。
- owner engine 意外销毁：原生协调器作废旧 URI，等待旧监听释放后由新 owner 按相同规则重启；通知存活窗口获取新 URI、重建会话并恢复业务状态，禁止继续分发失效地址。
- 显式退出应用：协调各 WebView 结束会话，停止共享服务，等待监听释放，再结束 engines/进程。
- 异常退出：由操作系统回收 socket；端口记录保留，下次重新绑定验证。

服务共享和 owner 恢复是本方案新增的宿主协调工作，不能仅靠修改 LocalWebServer 的端口参数完成。

## 5. /interpreter 路由与静态资源

### 5.1 页面入口

Web 根目录是完整 Vite dist 目录，`/interpreter` 是 Vue 路由，不是要求存在一个同名资源目录。

服务就绪后，宿主设置：

```text
contentUri = origin.resolve('/interpreter')
```

桌面 Web 构建明确使用 `createWebHistory()`；移除该构建路径中的 `VITE_ROUTER_TYPE=hash`。hash 模式的地址是 `/#/interpreter`，不符合本方案约定。

### 5.2 请求处理顺序

1. readiness 等宿主内部路径优先处理，并使用独立保留命名空间。
2. 存在的静态资源按实际文件返回，保留正确 MIME。
3. 对 GET/HEAD、Accept 包含 text/html、且匹配前端路由规则的请求，回退返回根目录 `index.html`，保留浏览器原请求 URL。
4. 其他请求返回 404；HEAD 不返回响应体。

首期路由规则覆盖 `/interpreter`、其受支持子路由及必要登录/业务跳转路由；应从前端路由约定维护，不能只覆盖一个入口。不存在的 JS、CSS、图片、WASM、source map、`/api` 和内部服务路径禁止回退成 HTML。路径越界与目录穿透请求仍需拒绝。

验收必须覆盖直接打开 `/interpreter`、F5 刷新、带 query 参数进入及前端跳转后的刷新。

### 5.3 Vite base

本方案从 HTTP origin 根目录部署，并使用 history 路由，因此桌面构建建议明确 `base: '/'`。生成的 `/static/...`、`/assets/...` 请求始终从服务根目录读取，避免深层路由下相对地址被解析到错误目录。

这是对上一轮通用相对路径建议的细化：当前已确定 history + 根路径部署，不再默认 `base: './'`。未来若改为子路径部署，必须同时调整 Vite base、Vue history base 和静态服务映射。

需检查运行时手工拼接的 URL、public 资源、Worker/WASM 路径。Vite 的 dev server 端口 8081 与应用静态服务是不同进程；开发服务占用 8081 时，应用按规则递增，不直接复用开发服务。

## 6. Debug / Release 资源隔离

### 6.1 目录约定

```text
web/conference-translation-control/        # submodule 源码
config/web-build.json                     # 分支与构建环境配置
build/web/debug/<build-id>/dist/            # npm 临时产物
build/web/release/<build-id>/dist/
build/package-workspaces/debug/<build-id>/  # 隔离的应用构建工作目录
build/package-workspaces/release/<build-id>/
apps/desktop/assets/web/debug/              # 当前工作区生成的 Debug 资源
apps/desktop/assets/web/release/             # 当前工作区生成的 Release 资源
apps/desktop/assets/web_demo/                # 原有测试页面及其 SDK 示例
```

Web 构建输出、业务生成 assets 和隔离构建目录不提交 Git。demo、桥接 SDK 源码及必要测试夹具继续作为源码管理；迁移它们时同步修改现有 JS 测试路径。

| 项目 | Debug | Release |
| --- | --- | --- |
| 默认 Vite mode | development | production |
| 资源路径 | assets/web/debug | assets/web/release |
| 最终包 | 仅本模式业务资源，可显式选 demo | 仅本模式业务资源，默认无 demo |
| 默认初始端口 | 18081 | 8081 |
| 端口/用户数据 | debug namespace | release namespace |
| 环境覆盖 | 支持显式指定 | 参数和构建清单明确记录 |

Flutter Profile 构建默认采用 Release 资源处理规则；运行数据使用独立 profile namespace，避免与正常 Release 实例互相干扰。应用构建模式与 Vite mode 是独立概念，`vite build --mode development` 仍是静态构建，不等同于 `npm run dev`。

### 6.2 替换与清理

先完成构建和校验，再替换目标资源：

1. 获取同模式资源替换锁，为本次构建创建独立临时目录。
2. npm 构建到新的 dist，校验首页和所有文件清单。
3. 将文件复制到目标模式的相邻临时目录，确认摘要。
4. 将旧目标改名保留为备份，再将新目录改名为目标；失败时回滚。该过程依靠锁和隔离构建工作区保证没有读者读取替换中间状态，不宣称多个目录操作是一个原子事务。
5. 将已校验的选定模式资源放入本次隔离的应用构建工作区。
6. 构建成功后再清理本次临时文件和可删除备份。

Release 只替换 release，Debug 只替换 debug。删除或移动前验证绝对路径位于允许的生成目录内，不对整个 `assets` 执行递归清空。运行中的应用使用自己的包内资源，不在原安装目录原地替换。

### 6.3 Flutter 打包边界

在本次隔离工作区中生成对应模式的 pubspec 资源声明，保留非 Web 资源，递归列出选定 Web 产物所在目录或文件。Flutter 普通目录声明不递归收录任意子目录，不能仅声明 `assets/web/`。

Release 最终资源路径：

```text
<exe-dir>/data/flutter_assets/assets/web/release/index.html
<exe-dir>/data/flutter_assets/assets/web/release/static/...
```

Debug 对应 `assets/web/debug/`。宿主按构建模式解析自己的包内目录，不依赖源码绝对路径。构建时还需检查最终 flutter_assets 和安装包，确认无另一模式文件、旧 hash 文件、node_modules 或 Web 源码；仅检查源码目录不够。

## 7. Submodule 与分支同步

### 7.1 引用与映射

新增 submodule 路径 `web/conference-translation-control`，`.gitmodules` 使用实际远程仓库 URL，不使用 `W:/GitHub/...` 本地路径。

以下为配置结构示例，分支值需要结合发布流程确认后落地，不代表当前分支已被指定为发布来源：

```json
{
  "schemaVersion": 1,
  "rules": [
    {"appBranch": "main", "appMode": "release", "webBranch": "main", "viteMode": "production"},
    {"appBranch": "main", "appMode": "debug", "webBranch": "test", "viteMode": "development"},
    {"appBranch": "gray", "appMode": "release", "webBranch": "gray", "viteMode": "gray"}
  ]
}
```

解析优先级：显式 Web SHA > 显式 Web 分支 > 应用分支与构建模式映射。未知分支默认报错，不猜测 Web 同名分支，也不静默使用 main。

PR 构建使用明确的 source/head branch；tag 和 detached HEAD 构建不能依赖 `git branch --show-current`。标签正式发布优先使用主仓库 gitlink 锁定的 Web SHA，或显式传入 SHA。

### 7.2 自动拉取流程

1. 在真实 Git 工作区初始化和同步 submodule。
2. 在任何会切换版本的操作前检查已有主仓库/submodule 修改；不 reset、clean 或覆盖用户工作。需要保留本地编辑时使用独立构建检出。
3. 根据映射解析并 fetch 指定远程分支，固定本次实际提交 SHA。
4. 在隔离检出中 checkout 该 SHA；构建使用 detached HEAD 是正常状态，无需制造本地跟踪分支。
5. 同步该 SHA 对应的递归子模块，再安装依赖并构建。
6. 写入构建清单。网络、认证、分支缺失或检出失败立即停止。

本地正常打包可以按映射自动取分支最新提交，但这不会自动提交主仓库的 gitlink 更新。要让正式版本可从源码精确重建，应将选定 gitlink 提交进主仓库或显式保留完整构建输入。

普通 `git submodule update --init --recursive` 只检出主仓库记录的提交；分支跟随需要 `--remote` 或脚本显式 fetch/解析分支。配置 `.gitmodules` 的 branch 并不意味着普通 update 会自动拉取最新代码。

### 7.3 Windows 共享盘和凭据

当前准备脚本从共享盘复制源码，排除 `.git`，本地副本不能承担自动 Git 分支同步。

首期方案：在真实 Git 工作区解析并固定 Web SHA，导出该提交的完整构建输入到本地短路径工作区，再在本地执行 npm 和 Flutter。导出需要包含仓库内的 vendor 依赖和必要子模块文件；Git LFS 仓库需先取到实际对象，不能打包指针文件。

复制排除 `.git` 文件与目录、node_modules、旧 dist、构建缓存；环境文件按明确构建输入提供，避免任意本地文件混入。另一个可选实现是在本地短路径维护真实 clone，由同一脚本检出锁定 SHA。

私有 submodule 的 CI 使用具备对应仓库读取权限的 token 或 SSH key；不能假设主仓库默认凭据具备跨仓库权限。凭据不写入资源或构建日志。

## 8. 自动打包流程

### 8.1 拟新增入口

统一由构建脚本负责下面流程，参数名为拟定接口：

```powershell
# 正常 Release：同步映射分支并重新构建 Web
./tool/package_windows.ps1 -Architecture x64 -WebBranch main -WebMode production

# 指定 Web 提交复现构建
./tool/package_windows.ps1 -Architecture x64 -WebCommit <sha> -WebMode production

# Debug：同步、生成 debug assets，再运行应用
./tool/run_windows.ps1 -BuildWeb -WebBranch test -WebMode development
```

建议新增 `tool/build_web.ps1` 作为统一编排入口，必要时由 Node 脚本封装跨平台 Vite 调用。Windows 的现有 `VITE_ROUTER_TYPE=hash vite ...` 属于 Unix 环境变量写法，不能直接作为桌面打包命令。

Web 项目新增 `build:desktop`，调用 Vite 构建、强制 history 路由并接受独立 mode/outDir。Node/npm 版本固定，使用 `npm ci` 和 package-lock；锁文件不匹配立即失败。桌面应用打包不调用 Web 的 zip-dist 步骤，也不启动 Vite dev/preview server。

```mermaid
flowchart TD
    Input[解析应用模式与 Web 来源] --> Sync[初始化 submodule / fetch / 固定 SHA]
    Sync --> Web[npm ci + npm run build:desktop]
    Web --> Check[校验 dist / 生成资源清单]
    Check --> Assets[替换对应模式 assets]
    Assets --> Stage[准备隔离工作区 / 生成 pubspec]
    Stage --> Flutter[Flutter 构建]
    Flutter --> Verify[校验最终资源与构建身份]
    Verify --> Package[生成安装器与便携包]
```

执行 npm、Flutter 等外部程序后显式检查退出码，任何失败停止后续步骤。发布流程不以旧 dist、旧 assets 或构建缓存作为失败兜底。

### 8.2 触发边界

正式发布入口统一为 `tool/package_windows.ps1`，CI 和 IDE 发布任务均调用该入口。正常 Release 路径强制调用 Web 构建。

普通 `flutter build windows --release` 不会自动调用 PowerShell 脚本；本方案首期不承诺该裸命令触发 npm。若必须支持裸命令，应增加 CMake 构建依赖，并解决 Flutter asset 收集前的执行顺序，不能只在安装器生成后补拷贝。

`-SkipBuild` 明确定义为复打包已有完整应用：不更新 Web 分支、不替换资源，并校验 exe 版本及 Web 清单。需要新 Web 内容时必须执行完整构建。

Debug 默认启动可复用已校验 debug assets；显式 BuildWeb 或资源缺失时构建。正常 Release 不允许默认复用旧业务资源。用于 CI 的预构建 artifact 作为显式、带摘要的输入，是同一次流水线 Web 构建的复用。

### 8.3 CI 与构建清单

新增一次性的 Web resolve/build job，固定 SHA，安装依赖、生成 release dist 和摘要，再上传 artifact。x64 和 ARM64 job 获取同一 artifact，各自打包 Flutter；universal 合并时核对版本、Web SHA 和资源摘要一致。

构建清单至少包含：schemaVersion、应用版本/build、应用 SHA、Web 请求分支和实际 SHA、应用模式、Vite mode、入口路径、Node/npm 版本、lockfile 摘要、资源树摘要、构建时间。

资源摘要以排序后的相对路径及逐文件内容哈希计算，排除清单自身，避免自引用；Web artifact 同时保存完整清单。运行端和打包脚本读取同一份身份信息，避免环境选择与真实资源不一致。

## 9. 用户状态、桥接和启动配置

### 9.1 端口复用只能降低状态变化频率

origin 由协议、主机、端口组成。复用端口时，同一 WebView 用户数据目录可以继续访问同源存储；端口冲突并切换后，localStorage、IndexedDB 等 origin 存储空间发生变化。端口记录本身不迁移数据。

现有 Web 的 serverUtils 在模块加载时就读取 localStorage，包括 token 和节点配置。因此需要：

- 将登录凭据和关键设置纳入宿主的稳定持久化，凭据使用系统安全存储；按环境和用户隔离。
- Web 启动先等待桥接和状态恢复，再导入/初始化会读取存储的业务模块，不能等 Vue mounted 后才恢复。
- 需要 localStorage 兼容的字段可在启动时回填；业务更新通过明确存储适配层同步宿主，不依赖进程退出时才保存。
- logout 同步清除宿主记录和当前页面数据；切换端口后不能恢复已注销状态。
- 多窗口状态更新明确广播/版本控制，不能简单让每个窗口覆盖整个快照。
- IndexedDB 等较大数据若需要跨端口保留，另行定义迁移方案；不声称恢复 token 就等于迁移所有浏览器存储。

### 9.2 业务身份与桥接

将当前 `isBundledDemo` 拆分为明确资源类型，例如 bundledBusiness、bundledDemo、externalDirectory、remoteUrl。业务资源使用稳定 `appId + mode + environment` 配置域，不能继续被识别为 builtin demo，也不能用动态端口决定快捷键持久化身份。

每个窗口继续独立注册桥接、执行文档 ready 握手、获取 window context。共享 HTTP 服务不等于共享 WebView controller 或桥接会话。Web SDK 必须包含在业务构建中，或通过有版本约定的宿主注入提供，不能依赖 demo 目录残留文件。

### 9.3 启动与后端

当前 `startup.json.url` 可以优先进入远程页面。正式内置资源包默认写入空 URL，避免绕过本地服务；未来可扩展结构为明确的 bundled/external 模式，并兼容旧配置。发布构建禁止意外携带开发者绝对 WEB_ROOT。

API、WebSocket 使用明确环境配置，确认服务端接受 localhost 动态端口 origin。使用跨站 Cookie 时还需验证凭据请求及浏览器 Cookie 策略；OAuth/支付回调若要求固定 URL，需要单独适配。不能仅凭页面可打开判断完整业务已接通。

## 10. 实施拆分与验收

### 10.1 建议顺序

1. 拆分 demo 和业务资源身份，明确 debug/release namespace。
2. 实现端口记录、绑定重试、localhost 监听及 readiness。
3. 增加 history fallback，加载 `/interpreter`，验证路由和静态资源。
4. 实现共享服务协调、owner 恢复和单实例接入。
5. 接入宿主状态持久化，完成端口切换下的登录恢复。
6. 接入 submodule、npm 构建、资源隔离与发布脚本。
7. 更新 CI，复用同一 Web artifact，补充打包校验并同步现有说明。

### 10.2 验收矩阵

| 场景 | 预期结果 |
| --- | --- |
| 首次 Release 启动 | 优先 8081，成功后保存并加载 `/interpreter` |
| 正常退出重启 | 优先上次成功端口 |
| 历史端口及随后两个端口被占用 | 递增到可用端口，保存新值；不加载占用者页面 |
| IPv4/IPv6 一侧冲突 | 本轮已绑定监听关闭，再选择下一端口 |
| 目录缺失、权限错误、启动取消或超时 | 明确结束，无遗留监听，不覆盖成功记录 |
| 端口配置损坏或写入失败 | 损坏时回退；写失败有日志，运行服务仍可明确呈现 |
| 主窗口和多个业务副窗口 | 同一资源共享 origin，窗口桥接/上下文独立 |
| 主窗口托盘隐藏及恢复 | 服务和网页会话继续运行 |
| owner engine 意外重建 | URI 作废和重发布正确，存活窗口可恢复 |
| 同 profile 二次启动 | 唤回已有实例，不覆盖端口记录 |
| 直接进入、刷新 `/interpreter` 和受支持子路由 | 首页回退正确、前端路由正常 |
| 缺失 JS/CSS/WASM、未知 API、越界请求 | 404 或拒绝，不返回首页 HTML |
| 端口变化、应用升级、logout 后重启 | 应恢复的状态恢复；已注销凭据不复活 |
| Debug → Release → Debug 连续构建 | 各模式资源、端口和用户数据互不覆盖 |
| npm 失败、分支缺失、拉取失败 | 发布停止，不使用旧资源冒充新构建 |
| submodule 有本地修改 | 不覆盖编辑；明确停止或使用隔离检出 |
| 检查安装器和便携包 | 包内仅包含对应模式完整资源，无旧 hash 文件 |
| x64、ARM64、universal | 同一 Web SHA、同一资源摘要 |
| 非默认安装路径及共享盘准备流程 | 无源码绝对路径依赖，Git 同步边界正确 |

实际实施与已完成验证记录见 [构建说明](web-bundling.md)。本表为完整验收目标，不代表所有后端业务和平台已完成验证。

## 11. 技术依据

- [Dart HttpServer.bind](https://api.dart.dev/dart-io/HttpServer/bind.html)：监听地址、端口和绑定语义。
- [Flutter assets](https://docs.flutter.dev/ui/assets/assets-and-images)：资源声明及普通子目录需要分别收录。
- [Vite production build](https://vite.dev/guide/build.html)：静态构建与 base 路径约定。
- [Git submodule](https://git-scm.com/docs/git-submodule)：固定提交和远程分支更新语义。
- [npm ci](https://docs.npmjs.com/cli/v11/commands/npm-ci/)：锁文件驱动的依赖安装。
- [MDN origin](https://developer.mozilla.org/en-US/docs/Glossary/Origin) 与 [localStorage](https://developer.mozilla.org/en-US/docs/Web/API/Window/localStorage)：端口属于 origin，浏览器存储按 origin 隔离。
