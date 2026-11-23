# Jenkins WEB_SCRIPT 的 hash 构建选项

日期：2026-11-23。

## 根因

WEB_SCRIPT 的 Active Choices 脚本只读取 catalog.json 中当前 WEB_BRANCH 的 scripts；故障不在下拉控件。此前 config/web-build.json 只列出 history 构建名，web_script_policy.cjs 又要求命令严格等于单条 `vite build --mode <环境>`。Web 仓库的 hash 指令包含 `VITE_ROUTER_TYPE=hash`、可选控制台开关及 `&& node scripts/zip-dist.js`，因此全部被目录过滤。

仅增加选项不够：Windows cmd 不支持 POSIX 环境变量前缀，原构建器还强制 history，宿主也只支持 `/interpreter` 入口。此次同时修复目录展示、Windows npm 执行和 hash 页面启动。

## 支持范围

当前 Web 仓库提供的七个完整 hash 打包指令全部纳入配置，只有选中分支实际存在且命令符合约定的指令才展示：

| 指令 | Vite mode | 附加行为 |
| --- | --- | --- |
| build:hash | production | hash 路由及 ZIP 后处理 |
| build:test:hash | development | hash 路由、VITE_SHOW_CONSOLE=true 及 ZIP 后处理 |
| build:gray:hash | gray | hash 路由及 ZIP 后处理 |
| build:oem:hash | oem | hash 路由及 ZIP 后处理 |
| build:huoxing:hash | huoxing | hash 路由及 ZIP 后处理 |
| build:captioncube:hash | captioncube | hash 路由及 ZIP 后处理 |
| build:cn-test:hash | cn-dev | hash 路由及 ZIP 后处理 |

`dev:hash` 是常驻开发服务器，`zip:dist:hash` 只压缩已存在的 dist，均不是完整打包命令，不作为独立 WEB_SCRIPT 构建选项。后续新增环境的完整 hash 构建指令需同步环境映射与测试；不能只因为名称包含 hash 就允许任意 shell 命令。

## 执行与加载

目录枚举和实际构建共享同一校验器。脚本必须是已审核的 hash 环境前缀、对应环境 Vite 构建和固定 ZIP 后处理，不接受额外命令或 npm pre/post hook。

在隔离的临时 Web checkout 内，把选中 npm script 改写为 Windows 可执行形式 `vite build --mode <环境> && node scripts/zip-dist.js`，环境变量由进程 API 传入，再执行原脚本名称的 `npm run`。执行后恢复该临时 package.json，不改用户 Web 工作区。构建清单保留原始命令与 SHA-256；ZIP 后处理目录预先创建，以适应干净检出。

Web 清单记录 `routerType=hash`、入口 `/#/interpreter` 和独立 `interpreter-<环境>-hash` profile。Dart 宿主从内置 ZIP 解压后，将页面导航到 `http://localhost:<端口>/#/interpreter`。history 构建仍使用原入口。原始 Web 脚本的 dist.zip 是后处理产物；宿主 ZIP 交付仍按既有完整清单校验后生成，避免混用带外层 dist 文件夹的 ZIP。

## Jenkins 同步

先提交应用修复，再从 Git 导出 Jenkinsfile、tool、config，生成新的不可变工具快照，更新 installation.json 与在线节点环境；不修改已有快照、不重启正在运行的任务。刷新 refresh-web-build-options 后，WEB_SCRIPT 会按所选 WEB_BRANCH 读取新目录，刷新构建参数页面即可看到新选项。

构建必须选择含本次 hash 入口支持的应用 SHA/分支。旧应用只有 history 入口，即使使用新工具构建 hash Web，也不能保证正确导航；SOURCE_BUILD 会固定历史应用和 Web 提交，不能用它替代新功能验收。

验证包含：七种脚本的列举与命令校验、拒绝额外 shell 命令和 hooks、真实 npm 执行的跨平台适配与 ZIP 后处理、清单 hash 入口和 Dart 入口校验、Jenkins 目录刷新及 Active Choices 求值。

## 同步及实际打包验收

修复提交 `bd56f2936102e8c4fac1967e4725533f0878d692` 已推送到 `codex/zip-versioned-assets`。Jenkins 工具快照更新为 `6cb670045512072b94a0e8f210eff26996abce24ffe637eeb018d75a219610c9`，目录刷新任务 #2 成功，得到 78 个兼容 Web 分支。直接求值实际 WEB_SCRIPT 参数的 Active Choices 脚本，确认 test 分支七个 hash 构建选项均可选择。

按用户指定 `WEB_BRANCH=test`、`WEB_SCRIPT=build:gray:hash` 执行三次 Release/universal 构建，均成功：

| Jenkins | 应用版本 | 固定来源 | 安装器 |
| --- | --- | --- | --- |
| #22 | 2.3.9+22 | 修复 SHA，Web test SHA 首次解析 | [下载](http://192.168.0.37:18080/downloads/22/simultaneous-interpreter-2.3.9%2B22-windows-universal-release-setup.exe) |
| #23 | 2.3.10+23 | SOURCE_BUILD=22，固定相同源码 | [下载](http://192.168.0.37:18080/downloads/23/simultaneous-interpreter-2.3.10%2B23-windows-universal-release-setup.exe) |
| #24 | 2.3.8+24 | SOURCE_BUILD=23，按要求版本改为 2.3.8、build 加一 | [下载](http://192.168.0.37:18080/downloads/24/simultaneous-interpreter-2.3.8%2B24-windows-universal-release-setup.exe) |

三次应用 SHA 均为上述修复提交，Web SHA 均为 `8d1e63b8f08572d75d44e6bfe23160899c44b133`，npm script 原始命令摘要一致。真实构建日志确认执行 npm run build:gray:hash 与 ZIP 后处理，资源清单入口为 `/#/interpreter`，profile 为 `interpreter-gray-hash`。

三次均通过主流水线分析和测试、x64/ARM64 子任务启动及资源验证、通用安装器安装内容验证。桌面测试 59 项通过；hash 脚本策略及 npm 跨平台执行集成测试通过。三份最终安装器均核对归档 SHA-256，免登录下载 HEAD 返回 200。

额外使用独立 AppId、相同测试安装路径与归档原始载荷执行两组真实覆盖安装：`2.3.9+22 → 2.3.10+23` 和 `2.3.10+23 → 2.3.8+24`。均确认实际 EXE 版本、33 个安装文件与输入一致，清除注入的旧 ZIP/散文件，Dart 按当前完整版本创建独立解压目录并保留旧版本缓存，本地 HTTP 服务成功返回 hash 资源身份。测试安装结束后卸载，不替换用户安装。

范围为 ARM64 本机隔离安装、真实应用进程与静态服务验证；x64 启动通过 Windows 模拟运行，未做独立 x64 实机或人工页面功能验收。复现脚本、两组报告、安装日志及三个构建记录已归档至 #22/#23/#24 的 hash-version-validation 目录，见 [验收汇总](http://192.168.0.37:18080/job/simultaneous-interpreter/24/artifact/hash-version-validation/summary.json)。本文追加验收记录的提交晚于三份安装包，包内源码身份仍为 `bd56f29…`。
