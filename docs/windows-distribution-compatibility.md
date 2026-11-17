# Windows 分发安装包架构修复（2026-11-17）

## 根因

用户提供的文件是 `simultaneous-interpreter-0.1.0+2-windows-arm64-debug-setup.exe`，安装器版本资源确认为 `0.1.0.2`，SHA-256 为 `2039a0eaa6a522eb800f0872d46ffd4c3503e8fde303b3392d27d42e5edb7f54`。

Inno Setup 的 `ArchitecturesAllowed` 不匹配时使用 `WindowsVersionNotSupported` 消息，原文正是 `This program does not support the version of Windows your computer is running.`。它指向 CPU/系统架构检查，不是缺少 WebView2、VC++ Runtime 或应用启动异常。ARM64 安装器限制为 `arm64`，不能用于 Intel/AMD 的 x64 Windows。用户提供的 Windows 11 家庭版 25H2 / 26200.9711 高于最低版本 22000；目标机系统类型尚未提供，但这条错误和 ARM64 包相结合，指向架构不匹配。

打包脚本此前省略 `-Architecture` 时自动采用构建机架构。本次构建环境为 ARM64，因此默认生成的单架构包容易被当成通用 Windows 包分发。

## 修复

- 单架构打包入口要求显式 `-Architecture x64|arm64`，并提示跨 PC 分发应使用 universal。
- 安装器保留正确的架构和系统版本门槛，将误导性的默认错误替换为中英文说明，明确要求的架构和应下载的包。
- 对不同架构 PC 分发使用现有 universal 流程，打包两套真实二进制。Intel/AMD 安装 x64，Windows 11 ARM 安装 ARM64。不能仅改文件名或放开 ARM64 包的检查。
- README 增加包选择与故障定位说明。

本次替代 Debug 包复用仓库已有 `0.1.0+8` 的 x64/ARM64 portable ZIP，重新编译通用安装器。没有重新编译业务代码，也没有将当前工作区中其他未提交修改纳入 payload；它不是原 `+2` 安装器的逐字节等价重打包。

## 验证

运行 `tool/test_inno_setup.ps1`（包括未指定架构时提前失败）及 `tool/test_universal_payload.ps1`。通用打包流程校验两套 payload 的版本、所有 EXE/DLL 的 PE 架构、Debug CRT 依赖和 Web 资源一致性。安装验证使用独立 AppId 和临时目录，避免覆盖当前应用。

结果：PowerShell 5.1 和 7 下的打包工具回归通过；双架构 payload 校验和通用安装器编译通过。本机 ARM64 隔离安装成功，251 个文件与输入逐一哈希一致，未安装 x64 payload，测试安装已自动卸载。报告：`C:/Users/lee/AppData/Local/Temp/si-install-content-7bd536667d534e2b9ed0bae272ab07f6/report.json`。

交付：`X:/XXXXXXXXXXXXXXXXXX/compatibility-20261117/simultaneous-interpreter-0.1.0+8-windows-universal-debug-setup.exe`（85,368,482 字节），SHA-256：`4dc388a95c388854799b4021059a14b892511c255a24e8a41b241f94f223aae3`，复制到共享目录后已重新核对哈希。原安装包保留。

目标 PC 的 x64 安装及启动仍需实机验收；本机 ARM64 安装结果不能代替目标 PC 验证。32 位 Windows、Windows 10 ARM64 不在支持范围。

参考：[Inno Setup ArchitecturesAllowed](https://jrsoftware.org/ishelp/topic_setup_architecturesallowed.htm)、[默认错误文本](https://github.com/jrsoftware/issrc/blob/main/Files/Default.isl)、[MinVersion](https://jrsoftware.org/ishelp/topic_setup_minversion.htm)。
