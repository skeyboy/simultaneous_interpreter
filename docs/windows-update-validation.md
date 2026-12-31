# Windows 更新验证记录

2026-12-31 在 [fix/update-environment-and-downgrade](https://github.com/skeyboy/simultaneous_interpreter/tree/fix/update-environment-and-downgrade) 分支验证。三组测试包使用应用提交 `2e85631a1c1ef48499735baa718a4c560812bd95` 和 Web 提交 `173f5335752c561a4bea830b59ad9013f37bb8dc`。版本通过 GitHub Actions 手动指定，没有创建正式发布或更新 CDN。

| 环境 | 版本 | 完整构建 | 通用包 | SHA-256 |
| --- | --- | --- | --- | --- |
| production | 2.3.10+49 | [#48](https://github.com/skeyboy/simultaneous_interpreter/actions/runs/52898023659) | [下载](https://github.com/skeyboy/simultaneous_interpreter/actions/runs/52898023659/artifacts/18304116846) | `0e03f27dc2419f932335e911cad66533824d6baf50fe3d562bc234e5db52db4a` |
| production | 2.3.11+50 | [#49](https://github.com/skeyboy/simultaneous_interpreter/actions/runs/52898297087) | [下载](https://github.com/skeyboy/simultaneous_interpreter/actions/runs/52898297087/artifacts/18302999920) | `8073a65c489423f9279975fcc0741c6707d85a093cfbe079c022c59423355906` |
| development | 2.3.10+51 | [#50](https://github.com/skeyboy/simultaneous_interpreter/actions/runs/52898301959) | [下载](https://github.com/skeyboy/simultaneous_interpreter/actions/runs/52898301959/artifacts/18302709916) | `f5ee4c4a8010f2f72a93d62b596b7ce78019f998dedb041c95f3bdbf1a4ec21c` |

摘要对应解压后的 setup.exe。三个构建均通过 x64 和 ARM64 检查及打包。安装向导回归还用较小的版本样本确认了同版本修复、低构建号覆盖拦截、选择其他安装路径时的降级拦截、开发版误选生产目录的拦截，以及拦截后继续升版。

[整包验证 #51](https://github.com/skeyboy/simultaneous_interpreter/actions/runs/52902580795) 在 GitHub 托管 Windows x64 机器上运行 `tool/test_windows_update_packages.ps1`，从前三次构建下载通用安装包，校验 SHA-256、产品名和四段版本后执行以下步骤，结果均通过。

1. 安装生产低版和开发版，检查各自的注册表项、目录、环境标识与已安装 EXE 版本。
2. 生产版升至 2.3.11+50，运行低版安装器。安装器拒绝覆盖并留下阻止日志，生产版仍为 2.3.11+50，开发版仍为 2.3.10+51。
3. 仅卸载生产版，再安装生产低版并升级到高版。两套应用的最终版本和目录均正确。

本次实际安装使用静默参数。应用更新服务以本地 HTTP 和模拟宿主验证断点恢复、SHA-256 不匹配、同 URL 换包、重装后复用原操作 ID 等场景。未在真实 CDN 上替换文件或用 Web 页面触发线上更新，未在 ARM64 真机执行安装。既有旧版安装器没有新向导的降级保护。

复测方式见[更新模块文档](../packages/app_update/README.md)。
