# Jenkins 30：更新中断恢复测试的子进程启动超时

第 30 次构建在 Analyze and test 阶段失败。静态分析通过，app_update 的 40 个测试中，仅 `killed process resumes its real HTTP partial with the original operation ID and installs` 失败。未执行原生打包、OSS 上传或成功推送。

直接失败信息为 `Worker checkpoint missing: []; HTTP ranges=[]`。`build.ps1:12` 只是 dart test 返回 1 后的统一异常。失败时没有 worker-started，也没有 HTTP 下载请求，说明超时发生在子进程首个可观察启动信号之前，不能将其直接判定为 HTTP Range 或更新安装逻辑错误。原脚本没有把 stderr 和提前退出码带入错误信息，因此原次失败缺少底层进程错误证据。

测试子进程原本导入整个 update_test.dart，仅为了使用 FakePlatform。这会连带编译测试运行器和整套测试依赖；父测试将 Dart 冷编译、启动、服务初始化和下载检查点都计入同一个 45 秒预算。本机单独重跑原用例通过，耗时约 23 秒；测量原 worker 到第一行输出约需 20.3 秒，表明该超时对负载和冷编译敏感。

修复仅修改测试设施：

- 把 FakePlatform 与主机元数据移到独立轻量支持文件，worker 不再导入整套测试。
- 先用独立的 2 分钟预算等待 worker-started，再用 20 秒预算等待真实下载检查点；保留实际 HTTP、强制终止、磁盘部分文件、原 operation/task ID、Range=bytes=10-、完整内容和安装交接校验。
- 持续收集 stderr；worker 提前退出立即报告退出码、stdout、stderr 和 HTTP ranges。超时和退出清理均终止进程并取消输出订阅。

在第 30 次构建的 SDK、依赖与工作目录中测试修改后，app_update 40 项全部通过，耗时约 17 秒，首项约 11 秒；改动文件静态分析通过。完整流水线重跑结果待回填。
