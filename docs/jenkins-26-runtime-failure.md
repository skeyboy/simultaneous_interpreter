# Jenkins 26：应用与 Web 资源格式不兼容

2026-11-23，第 26 次构建的 x64 #13 和 ARM64 #12 均完成 Release 编译、PE 依赖审核及便携 ZIP 打包，随后在 `smoke.ps1` 的 HTTP 资源身份探测中失败。主任务未进入安装器合并、OSS 上传或成功通知。检查阶段打印的预检 FAIL 来自预期失败用例，该检查阶段已通过，不能据此判定编译器或 Inno Setup 缺失。

构建记录固定的应用 SHA 为 `bb61df40f8c6258a7ef56db0f7899036163a0b90`，Web SHA 为 `a27bdde93867ddfe9968bb602a0d5f19025eb69c`，流水线工具快照为 `cf78300438a1f8ed46dd6078a75927ec7590d8d547fbd9ae52a82dc4ff1e92b8`。应用于本地时间 15:48 固定源码，而 ZIP 运行时功能在 16:05 才合并至 main。构建不会自动切换至稍后更新的分支提交。

旧 `desktop_runtime.dart` 将 assets 中的业务资源目录直接交给本地 Web 服务，未包含 `VersionedWebBundle` 解压逻辑；独立部署的较新 CI 工具则把资源生成为 `web-build.json` 和 `web.zip`。旧 LocalWebServer 启动前要求目录内存在 index.html，ZIP-only 目录不满足该条件，因而在绑定 HTTP 端口前抛出 `HTML directory must contain index.html`，最终两个架构均无法通过资源身份探测。已使用第 26 次实际打包目录和该源码的 Web 服务模块复现这一原始错误。根因是流水线允许旧应用运行时与新的 ZIP 打包工具组合，缺少构建前兼容性校验。

修复：应用通过 `apps/desktop/web-runtime.json` 声明支持 `zip-v1`。解析应用提交后、覆盖 CI 工具和构建 Web 前验证声明；不兼容的历史应用明确拒绝，不消耗新版本编号、不执行后续构建。`build-record.json` 记录 `webPackageFormat`。启动探测增加最后观察结果、进程退出码及 stdout/stderr 归档，保留原有严格资源身份校验。

回归测试覆盖缺失声明、仅目录格式、支持 ZIP 的应用、实际历史 SHA 拒绝、固定源码重建和版本计数不受失败检查影响。对第 26 次构建实际 checkout 的预检查同样明确拒绝。

已按原参数启动 [第 27 次完整验证](http://192.168.0.37:18080/job/simultaneous-interpreter/27/)：`test / build:gray:hash / release / universal / 2.3.8 / UPLOAD_OSS=true`，SOURCE_BUILD 留空。应用固定为修复提交 `71fd9cc762006a0812e28233f6a184540d2f1fdd`，Web SHA 与第 26 次相同；分配版本 `2.3.8+26`。该次在桌面 i18n 测试发现刷新按钮合并后的消息契约断言遗漏：产品已发送 refreshPage，本地化测试仍只期望原有四个字段。补齐第五字段后，英语、俄语、中文消息测试通过，修复提交为 `6e41e25d762ce9ba3b4161e9307a687ab19cf478`。

随后按同样参数启动 [第 28 次完整验证](http://192.168.0.37:18080/job/simultaneous-interpreter/28/)，应用为 `6e41e25`、Web 分支最新提交为 `8e9ad9ba4003686b40f401eb04e75d10e54fccf8`，版本为 `2.3.8+27`。最终结果 SUCCESS：x64 #14、ARM64 #13 均通过编译、ZIP 解压、资源身份、端口复用、冲突回退及损坏解压修复检查；universal 安装器在 ARM64 主机完成安装/文件一致性/卸载验证，33 个安装文件逐字节一致。OSS 回执确认覆盖，飞书成功推送已发送。固定 CDN 地址实测 HTTP 200，安装器大小 78,267,755 字节，完整 SHA-256 为 `dcdc82e12de174a5fb5a81f9db955650d6de7ed510b48b422327e5347291fb68`，与上传产物一致。详细证据见 [第 28 次验证记录](jenkins-28-verification.json)。本次在 Windows ARM64 主机执行，x64 应用运行验证使用系统的 x64 模拟能力；未在独立 x64 设备另做安装验收。
