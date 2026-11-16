# 本机打包缓存实施与实测（2026-11-16）

## 结果

本机 Windows ARM64、Node 24.22.1、npm 11.19.1，使用 `C:/si-web-serving` 的既有 Flutter/C++ 增量目录，固定应用版本 `0.1.0+8`、Web 提交 `608e90fee13e90761a9dbdd4207b59b82bfe85ff`、Release/production。

首次完整对照的两轮都生成 ARM64 安装器和 portable.zip，均使用 `lzma2/ultra64`。第一轮使用空的 Web 成品/安装依赖缓存，第二轮复用第一轮建立的缓存；npm 下载缓存、Flutter SDK 和原生增量目录没有清空。

| 阶段 | Web 缓存未命中 | Web 缓存命中 |
| --- | ---: | ---: |
| 完整打包墙钟时间 | 332.080 秒 | 193.524 秒 |
| Web 阶段 | 113.321 秒 | 5.916 秒 |
| 其中 npm ci | 48.131 秒 | 跳过 |
| 其中 Vite | 54.302 秒 | 跳过 |
| pub get / SDK 检查 | 3.908 秒 | 4.841 秒 |
| 代码生成 | 48.454 秒 | 42.582 秒 |
| Flutter Windows | 85.596 秒 | 64.575 秒 |
| Inno 安装器 | 70.484 秒 | 65.885 秒 |
| portable.zip | 3.268 秒 | 5.430 秒 |

本次完整打包减少 **138.556 秒（41.72%，1.716 倍）**。Web 阶段直接减少 **107.405 秒（94.78%）**，日志确认不再执行 npm ci、Vite。

这是单次本机对照，不能将总收益全部归因为 Web 缓存：其余阶段仍受原生增量状态、文件缓存及机器负载影响。后续校验时检测到其他 Web 构建同时运行，另一次 Vite 单独耗时达到 290.811 秒，故不将负载不同的追加校验当作同条件性能对比，也不承诺固定倍数。

## 快速压缩

在第二轮的原样二进制上使用 `-SkipBuild -Compression fast`，单独测量压缩，不把跳过编译后的总时间作为完整构建收益。

| 项目 | release / ultra64 | fast |
| --- | ---: | ---: |
| Inno 阶段 | 65.885 秒 | 24.531 秒 |
| 安装器大小 | 38.44 MiB | 57.31 MiB |

压缩阶段减少 **62.77%**；代价是安装器增加约 **18.87 MiB**。默认发布仍为 release；开发电脑反复验证安装时可显式选择 fast。

## 已实施

- Web 成品按完整输入内容寻址，命中时逐文件 SHA256 校验，跳过 clone/npm/Vite。
- 独立本地沙箱保留 node_modules；依赖键包括锁文件、配置、平台/架构、vendor/file 输入，源码变化但依赖未变时复用安装结果。
- 进程锁、损坏缓存拒绝、隔离发布及崩溃遗留锁处理。
- 保留 npm 下载缓存和 Flutter/C++ 增量目录，Web i18n 内容未变时不重写输出。
- NuGet 改为版本和必要输出驱动的增量恢复，补齐插件依赖关系及残缺包恢复。
- WebView2 bootstrapper 缓存七天，每次检查 Microsoft 签名，刷新失败停止。
- 单架构/通用打包的阶段计时，以及 `-Compression fast`、单架构 `-BuildOnly`。
- 默认仍 fetch 最新 Web 分支并解析完整 SHA；显式 `-OfflineWeb -WebCommit <sha>` 才跳过远端。

## 验证发现与修复

首次原脚本基准在 GitHub fetch 连续失败，约 70.7 秒后停止，未进入构建；这份失败记录不纳入加速对比。实测对照显式固定本地已有 SHA，采用离线 Git 模式，消除远端连接的不确定性。

首次三份 ZIP 各有 250 个文件，Web 资源摘要均为 `d067f861d945fef5b9bbb4cf057efef5f202080e683fa88c50614779b8a7e0b9`。全部业务文件摘要、文件集合、应用版本、架构及 Web SHA 校验通过；warm 与 fast 的全部解压文件逐字节相同。cold 与 warm 仅 web-build.json 不同，其余 249 个文件一致。

进一步检查发现源码准备脚本会将共享盘的旧 Web 生成目录拷回本地。虽然此次资源内容和 SHA 相同，构建时间及缓存来源清单被覆盖。已修复：

1. 源码同步排除 debug/release Web 生成目录，保留本地已构建资源。
2. 源码同步与打包共用工作区锁，避免标准入口在构建中覆盖资源。
3. 构建前记录所选 manifest 的 SHA256，最终包内 manifest 必须完全相同，否则停止打包。

另发现 Codex 每次终端调用的 `CODEX_TOOL_CALL_ID` 会令环境摘要变化。已仅排除这一启动器跟踪字段，其余环境仍参与摘要。完整集成测试通过真实 Git/npm 流程和本地小型编译器夹具验证：跨终端命中、成品损坏后重新构建、仅改源码时复用依赖、vendor/锁文件变化后重装依赖。生产 Web/Vite 的实包耗时由上表单独测量。

其他已通过的检查：Web 清单篡改/旧文件拒绝、模式/键隔离、缓存锁和失败清理、bootstrapper 损坏/过期/刷新失败、Inno 工具发现、通用 payload 去重、包版本并发分配、本地 i18n、脚本语法及 Dart 格式检查。版本并发测试在共享盘调用的后台任务曾失败，在本地工作区重跑通过。

修复后的追加实包验证也已通过：输入 manifest 与最终构建 manifest 完全一致；三份 ZIP 各 250 个文件的资源摘要和版本/架构一致；warm 与 fast 全部解压内容逐字节相同。追加 warm 与最初 cold 的差异仅为两份 JSON 元数据，业务资源和二进制相同。另已实测源码同步不再覆盖生成 Web，并在工作区打包锁被占用时拒绝同步。最终脚本已同步到本地 `C:/si-web-serving`。

## 使用

```powershell
# 从共享源码准备固定的本地目录；保留缓存与已生成 Web
./tool/prepare_windows_debug.ps1 -Destination C:/si-web-serving
cd C:/si-web-serving

# 常规打包自动启用缓存，仍同步远端
./tool/package_windows.ps1 -Architecture arm64

# 本机验证安装使用快压缩
./tool/package_windows.ps1 -Architecture arm64 -Compression fast

# 只构建可运行目录
./tool/package_windows.ps1 -Architecture arm64 -BuildOnly
```

缓存脚本或输入变化后的首次构建会重新建立相应缓存，后续相同输入自动复用。不会直接套用旧 exe；默认 build number 仍递增。

源码入口与复现方法见 [本机优化方案](local-packaging-performance.md)。原始首次实测结果、阶段 JSON、三份安装器及 ZIP 位于 `C:/si-web-serving/build/packaging-benchmark-final-20261116/`；`summary.json` 和 `payload-verification.json` 为首次性能与内容对照记录。追加清单保护校验放在其 `verified/` 子目录。
