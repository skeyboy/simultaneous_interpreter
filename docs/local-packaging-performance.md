# 开发电脑本地打包耗时分析与缓存方案

分析日期：2026-11-16。范围为这台 Windows ARM64 开发电脑的重复打包，不以 CI 缓存为重点。

本次只检查脚本、配置、现有本机日志与缓存目录，没有重新执行完整打包，也未修改构建行为。下列数字是历史记录，不是相同输入、相同负载下的受控性能对比。

## 1. 现有流程与实际耗时

单架构入口 `tool/package_windows.ps1`：

```text
解析版本 → Web Git fetch → 临时 clone → npm ci → Vite build
→ 校验并替换 Web assets → flutter pub get → 代码生成
→ Flutter Windows 构建 → 校验 → 复制 staging
→ 下载 WebView2 bootstrapper → 编译安装器 → 压缩 ZIP → SHA256
```

通用安装器入口 `tool/package_windows_universal.ps1`：

```text
解压两份 portable.zip → 校验版本/架构/Web 清单
→ 全文件 SHA256 去重 → 下载 bootstrapper → Inno 压缩 → SHA256
```

本机已有记录：

| 阶段 | 历史日志耗时 | 证据 |
| --- | --- | --- |
| npm 安装 568 个包 | 约 1 分钟 | `C:/si-web-serving/build/release-package-20261116.log:19` |
| Vite | 70 秒 | 同上 `:427` |
| 三个 build_runner 项目 | 6 + 4 + 21 = 31 秒；不含其他生成步骤 | 同上 `:476`、`:484`、`:501` |
| ARM64 Flutter Windows | 70.7 秒 | 同上 `:502` |
| ARM64 安装器编译 | 35.141 秒 | 同上 `:820` |
| x64 三个 build_runner 项目 | 17 + 8 + 19 = 44 秒 | `C:/si-x64/build/release-package-20261116.log` |
| x64 Flutter Windows | 388.1 秒 | 同上 `:81` |
| x64 安装器编译 | 41.125 秒 | 同上 `:401` |

另一次版本 0.1.0+6 的记录：

- npm 安装约 2～4 分钟；Vite Release 122 秒、Debug 164 秒。
- ARM64 Release Windows 构建 718.7 秒，x64 Release 384.4 秒。
- 通用 Release 安装器编译 272.828 秒，Debug 675.282 秒。
- 证据在 `dist/windows/validation-0.1.0+6/` 下对应日志。

这些记录说明 Web 重装、Windows 编译和压缩都有显著开销。不同记录的缓存状态、源码、压缩配置和机器负载不同，不能把差异全部归因于某一种缓存，也不能将不同轮次简单相加作为总时长。

## 2. 本机已经具备的缓存

- `NPM_CONFIG_CACHE` 已指向 `C:/Users/lee/Documents/developments/npm-cache`；下载缓存已经存在。
- `C:/si-web-serving/apps/desktop/build/windows/arm64/` 和 `C:/si-x64/apps/desktop/build/windows/x64/` 已有 CMake 构建目录。
- `tool/prepare_windows_debug.ps1` 同步源码时排除 `.dart_tool`、`build` 等目录，并明确保留目标的本地缓存。
- `package_windows.ps1` 没有主动执行 `flutter clean`。
- 已支持 `-PrebuiltWebDirectory`，用于复用明确选择的 Web artifact。
- 已支持 `-SkipBuild`，用于复打包现有完整二进制。

所以不需要每次打包前重新创建开发目录，也不应把“增加 npm 下载缓存”当作主要收益来源。

## 3. 按优先级优化

### P0：Web 构建产物缓存

位置：`tool/web_assets.cjs` 的 `main()`。当前每次使用随机临时目录，再运行 `npm ci` 和 Vite。相同 Web 输入仍重复执行全部步骤。

建议先解析本次实际 Web SHA，再按完整构建输入查询内容寻址缓存。命中时校验 artifact 清单，安装到所选模式 assets；未命中才安装依赖和构建。

缓存键至少包括：

- Web 仓库身份、完整提交 SHA（含固定的子模块/LFS 内容身份）。
- debug/release、Vite mode、history 路由、base。
- 实际参与构建的环境变量与环境文件摘要，包括 `VITE_*`、`NODE_ENV` 等。
- Node/npm 版本、运行平台和实际 Node 架构。
- 宿主 Web 构建脚本及相关配置摘要。

不能只用分支名或 package-lock 作为 Web 成品缓存键。分支会移动；源代码改变但 lockfile 不变时也必须重建。默认仍 fetch 并解析最新 SHA，再查缓存，保持现有更新语义。

已有 manifest 包含逐文件摘要，可沿用 `verify()` 检查缓存损坏。缓存保存原始构建时间；若复用时更新应用来源元数据，应明确区分本次打包上下文和原始构建来源。

按上面的本机 Release 记录，命中可以避开约 1 分钟安装和 70 秒 Vite，仍需支付 Git 解析、校验、复制时间。这里只估算被跳过的步骤，实际净收益需测量。

### P0：复用已安装的 Web 依赖

Web 内容变化但依赖未变时，成品缓存不会命中，这时第二层依赖缓存仍有用。

建议使用脚本管理的固定本地构建沙箱，保留 `node_modules`，以依赖指纹决定是否执行 `npm ci`。指纹包括 package.json、package-lock、项目 npm 配置、安装参数/脚本策略、Node/npm 版本、OS/实际 Node 架构，以及本地 file/vendor 依赖内容。依赖安装脚本引用的其他源码变化也应使对应缓存失效。

只有指纹一致且成功标记、必要依赖文件完整时才跳过安装。指纹改变或目录损坏时重新 `npm ci`，成功后写标记；失败不发布缓存。固定沙箱内的源码同步必须移除已删除的旧源码，不能仅覆盖拷贝；通过锁避免并发修改同一份依赖目录。

仅把临时目录改为固定目录却继续无条件执行 `npm ci`，无法达到此目的：npm 会先删除现有 node_modules。见 [npm ci 官方说明](https://docs.npmjs.com/cli/v11/commands/npm-ci/)。

`--prefer-offline` 可作为下载缓存的补充，不能替代上述两层缓存。

### P1：保留 Flutter/C++ 增量构建，并减少无效代码生成

本机继续复用 `C:/si-web-serving` 与 `C:/si-x64`，不在每次打包前清理 `.dart_tool`、Windows build、ephemeral、NuGet packages。两种架构继续使用独立工作区与工具链。

当前 `tool/generate.dart` 串行执行 Web i18n、slang 和三个 build_runner。日志证明已有部分 skipped 输入，但每次仍有启动与分析成本。

优先确保生成器在内容相同时不重写文件；例如 `tool/generate_web_i18n.cjs` 当前无条件 writeFileSync。保留 build_runner 原有增量缓存；之后再增加“完整输入指纹 + 输出存在/摘要检查”的跳过机制，包含生成器版本、配置、依赖、源码和输出缺失情况，不能只看 Git HEAD——开发电脑有未提交修改。

暂不把完整 Flutter Release 成品缓存作为第一步。应用版本/build number、Dart defines、未提交源码、生成代码、原生代码和工具链都属于输入；当前默认 build number 自动增长，直接套用旧 exe 会破坏版本身份校验。

### P1：NuGet 下载目标改为真正的增量依赖

`third_party/flutter_inappwebview_windows/windows/CMakeLists.txt:30` 使用 `add_custom_target(... ALL)`，每轮默认构建都会调用三次 `nuget install`。这不等于每次都会重新下载，但存在重复进程、检查与潜在网络开销。

建议使用 `add_custom_command(OUTPUT ...)`，按包版本与依赖文件决定是否恢复；成功生成 stamp，声明必要输出，并将插件构建依赖挂到恢复目标上。还要处理包文件丢失但 stamp 尚存的情况。

这项没有独立阶段耗时，不能声称是几分钟的主要来源。目标总会执行的语义见 [CMake 官方说明](https://cmake.org/cmake/help/latest/command/add_custom_target.html)。

### P1：为本机打包提供快速压缩档位

`tool/windows/installer.iss:50` 当前使用 `Compression=lzma2/ultra64`，同时保留 solid 压缩和文件去重。该配置偏向小体积，反复测试安装时成本较高。

建议新增可选压缩参数：本机快速验证用 `lzma2/fast` 或 `normal`，发布时保留当前高压缩配置；实测压缩时间、安装包大小与安装完整性后再确定默认值。[Inno 官方说明](https://jrsoftware.org/inno-setup/documentation/topic_setup_compression.htm)明确指出高压缩等级会增加耗时。

压缩档位不改变输入文件内容，但要继续验证解包/安装后的文件摘要。不建议首轮实现复杂的 solid 压缩块缓存。

当前 `-PortableOnly` 可以跳过单架构 Inno 安装器编译，但仍会生成 ZIP。若只验证本机应用，直接运行已构建目录里的 exe；可另加只构建、不归档的入口。

### P2：减少重复压缩、复制和网络访问

- 仅需要通用安装器时，两种架构先 `-PortableOnly`，避免先生成两份不会使用的单架构安装器。
- 后续可让通用打包接受已验证的本地 bundle 目录，避免“压缩两个 ZIP → 解压 → 再压缩安装器”；保留现有全部版本/架构/Web 校验。
- staging、安装器临时输出都放本地 SSD，完成后再复制到 W:。历史日志存在直接输出到 W: 的情况；目前不能定量区分网络盘和压缩本身的耗时。
- WebView2 bootstrapper 在两个入口均每次下载。可按固定版本/摘要缓存，并在使用时继续检查 Microsoft 签名；滚动下载地址需有显式刷新策略。
- 显式固定 Web SHA 且对象已在本地时，可新增离线选项跳过 fetch。当前即使传 WebCommit 也仍 fetch。历史日志有 GitHub 连接重试和两次约 21 秒超时；离线应由用户主动选择，不能远端失败后静默拿旧分支产物。
- 这台电脑为 ARM64，日常先生成原生 ARM64；需要验证跨架构发布时再生成 x64/通用包。日志中的 x64 388 秒与 ARM64 71 秒不是受控对比，不能全部归因为模拟执行。

## 4. 现有参数立即可用的方式

仅修改桌面代码、明确沿用已确认的同模式 Web artifact 时：

```powershell
cd C:/si-web-serving
./tool/package_windows.ps1 -Architecture arm64 -BuildMode release `
  -PrebuiltWebDirectory C:/si-web-serving/apps/desktop/assets/web/release `
  -PortableOnly -OutputDirectory C:/si-web-serving/dist/windows
```

此命令复用的是本地已有 Web，不会检查远端是否更新。使用前确认它就是期望的 Web 提交与环境。它仍会进行 pub get、代码生成、Flutter 构建和 ZIP 压缩。

只调整安装器或启动配置时，可以使用现有 `-SkipBuild`，但必须传入现有 exe 对应的确切 ReleaseVersion/BuildNumber。它不会纳入新代码，也不能用来改变应用版本。

## 5. 建议实施与验收顺序

1. 先补阶段计时：Git、clone、npm、Vite、pub、每个生成器、Flutter、staging、下载、Inno、ZIP、校验分别记录秒数与缓存命中原因。
2. 实现 Web 成品缓存与依赖复用，保持默认 fetch、完整输入键与清单校验。
3. 增加本机快速压缩/仅构建入口；保留发布高压缩档位。
4. 优化无变化生成、NuGet 恢复与 bootstrapper 缓存。
5. 有数据证明后再优化通用包目录输入和增量资源复制。

验证场景至少包括：首次构建、完全相同输入第二次构建、仅修改桌面代码、仅修改 Web 源码、修改依赖锁文件、切换环境/模式、删除部分缓存输出，以及双架构共用同一 Web 内容。分别比较总耗时、阶段耗时、缓存命中率、包内版本/架构/Web 摘要。

预期最直接的收益是：仅改桌面代码时跳过整个 npm/Vite 阶段；改 Web 但未改依赖时跳过 npm 安装；仅调安装器时复用完整二进制。以上为初始分析；实施与实测结果见下文。

## 6. 已实现的本机加速入口

后续实施已加入自动 Web 成品缓存、独立沙箱中的依赖复用、逐阶段计时、NuGet 增量恢复、签名校验的 WebView2 工具缓存，以及快速压缩和只构建入口。Web i18n 内容未变时不再重写文件。默认仍拉取远端解析实际 SHA；发布默认仍为 ultra64 压缩。

```powershell
# 在共享源码更新后，同步到同一个本地工作区，保留原生/Dart 缓存
./tool/prepare_windows_debug.ps1 -Destination C:/si-web-serving
cd C:/si-web-serving

# 正常打包：自动查询 Web 缓存，仍获取远端分支最新 SHA
./tool/package_windows.ps1 -Architecture arm64

# 本机安装验证：使用快速压缩，内容与高压缩输入一致
./tool/package_windows.ps1 -Architecture arm64 -Compression fast

# 只生成可运行应用目录，不生成安装器或 ZIP
./tool/package_windows.ps1 -Architecture arm64 -BuildOnly
```

参数说明：

- `-WebCacheDirectory <local-path>`：自定义缓存位置；默认 `%LOCALAPPDATA%/SimultaneousInterpreter/build-cache/web-v1`。
- `-DisableWebCache`：本次不读写 Web 成品缓存、不复用依赖，保留原有 Flutter/C++ 增量构建。
- `-OfflineWeb -WebCommit <40-character-sha>`：显式使用本地已有提交，不访问 Git 远端。没有完整 SHA 或本地对象缺失时失败；不会猜测旧分支。
- `-Compression fast|release`：控制安装器压缩，单架构和通用入口均支持；默认 release。
- `-BuildOnly`：完成构建及版本/架构/Web 校验后返回，省略 staging、运行库打包、安装器和 ZIP。
- 每次单架构输出新增 `*.timings.json`、实际 Web 构建输出 `*.web-timings.json`。通用安装器也输出阶段计时。

缓存键包含 Web SHA、mode、Vite mode、Node/npm、实际运行架构、构建脚本及配置、继承环境的摘要，仅排除每次终端调用变化的启动器跟踪字段 CODEX_TOOL_CALL_ID。环境仅保存哈希，不将凭据值写入清单。依赖键另含锁文件、package.json、项目 npm 配置和 vendor/file 输入；存在未知本地输入或生命周期脚本时采用保守失效。

依赖缓存复用前执行 npm 依赖树完整性检查。Web 成品命中时验证全部文件摘要；损坏条目不使用，重建成功后隔离旧条目并发布新产物。依赖指纹改变使用另一份沙箱，不清理开发者的 Web checkout。跨工作区访问同一缓存时使用进程锁，冲突会明确失败；崩溃遗留锁只在原进程已不存在时回收。

WebView2 滚动下载缓存有效期七天，每次使用都验证 Microsoft 签名；刷新失败停止打包，不静默沿用过期文件。Dart/Flutter 仍使用自身的依赖与增量机制，未将默认递增版本的 exe 当作可直接复用的缓存。

本地源码同步额外排除已生成的 debug/release Web 目录，并与打包使用相同的工作区锁，防止共享盘里的旧产物覆盖本地刚构建的资源。非 SkipBuild 打包会比较构建前选定的 Web manifest 与最终包内 manifest 的 SHA256，发现替换或旧输出时停止。

可复现测试命令：

```powershell
./tool/benchmark_windows_packaging.ps1 `
  -Architecture arm64 -WebCommit <40-character-sha> -WebMode production `
  -OfflineWeb -OutputDirectory C:/si-web-serving/build/my-new-benchmark
```

基准输出目录必须不存在。脚本固定一份版本身份，在独立空 Web 缓存下先构建 cold，再以相同参数构建 warm，两轮均保留原生增量目录且使用相同高压缩。第三轮 fast 复打包 warm 的原样二进制，只用于比较 Inno 压缩阶段和体积，不能将 fast 总时长与完整构建直接比较为缓存收益。最后读取三份 ZIP，逐文件校验 Web 摘要、资源集合、架构/版本/Web 身份，并比较解压内容。

实测记录见 [本机打包加速验证](local-packaging-benchmark-20261116.md)。
