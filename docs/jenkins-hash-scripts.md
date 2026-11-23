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
