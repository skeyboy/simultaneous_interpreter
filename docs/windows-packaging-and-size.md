# Windows 安装包压缩与 Debug / Release 构建

打包现在先执行统一的依赖与能力检查，再使用独立短路径暂存。
检查项、自动处理范围、故障矩阵和诊断报告见 [打包前置检查](windows-package-preflight.md)。

## 两种 EXE

`simultaneous_interpreter.exe` 是应用程序，需要同目录 DLL 和 data；`*-setup.exe` 是将整套运行文件安装到电脑的安装器。Debug/Release 决定应用构建模式，x64/ARM64 决定目标架构，是不同维度。

`tool/package_windows.ps1 -BuildMode debug|release` 分别生成对应模式安装器和便携包，默认 release。包名统一为 `simultaneous-interpreter-<version>+<build>-windows-<architecture>-<mode>-setup.exe` 或 `-portable.zip`。两种模式均先构建 Web、更新对应 assets，再构建 Flutter。

打包的 Debug 保留 Flutter Debug/JIT，原生模块统一使用 `/MD` 正式 CRT，并附带匹配架构的可分发运行库，不再依赖 Visual Studio Debug CRT。Release 使用 AOT 和正式 VC 运行库。两种安装器的 AppId、默认安装目录、快捷方式和卸载项隔离，可同时安装。根因及检查方式见 [Debug CRT 修复](debug-crt-packaging-fix.md)。

## Debug 应用 EXE

先从共享盘准备本地目录，避开正在使用的调试工作区：

```powershell
# 在 W:/pnuts_workspace/simultaneous_interpreter 执行
./tool/prepare_windows_debug.ps1 -Destination C:/si-web-serving

cd C:/si-web-serving
./tool/package_windows.ps1 -BuildMode debug -Architecture arm64 `
  -WebBranch test_yz_2.3.8 -WebMode development `
  -IsccPath 'C:/Program Files/Inno Setup 7/ISCC.exe'
```

当前 ARM64 SDK 输出 `apps/desktop/build/windows/arm64/runner/Debug/`；x64 SDK 对应 `windows/x64/runner/Debug/`。运行其中的 simultaneous_interpreter.exe。复制给同事调试时保留整个 Debug 目录，不只复制 exe；接收机器需要匹配的调试运行库/开发环境。需要脱离开发环境分发时使用 Release。

`tool/run_windows.ps1 -Destination C:/si-web-serving -BuildWeb` 可一并构建 Debug Web、准备本地目录并运行 Flutter。

## Release 安装器 EXE

```powershell
cd C:/si-web-serving
./tool/package_windows.ps1 -BuildMode release -Architecture arm64 `
  -WebBranch test_yz_2.3.8 -WebMode production `
  -IsccPath 'C:/Program Files/Inno Setup 7/ISCC.exe'
```

输出位于 `dist/windows`：setup.exe 安装器、portable.zip 便携包和 sha256。`-PortableOnly` 只生成便携包；`-SkipBuild` 只复打包已经构建且版本、模式匹配的产物，不触发新资源构建。正常构建自动执行 npm，自动递增 build，不修改源码版本。

应用模式与 Web 环境独立：`flutter --debug` 不代表 Web 一定连接测试环境；Web 环境由 `build_web.ps1 -WebMode` 决定。

## x64 / ARM64 通用安装器

本机是 Windows ARM64。ARM64 使用当前 Flutter SDK；x64 使用项目此前验证过的独立 SDK，并在当前 PowerShell 进程设置环境，避免 SDK 自动切回 ARM64：

```powershell
$env:PROCESSOR_ARCHITECTURE='AMD64'
$env:PATH='C:/si-tools/flutter-3.47.8-x64/flutter/bin;'+$env:PATH
dart --version # 必须显示 windows_x64
```

两种架构使用独立本地工作区、相同 Version/BuildNumber 和同一 Web artifact。先生成 ARM64 资源，再以 `-PrebuiltWebDirectory` 传给 x64，避免重复拉取与构建：

```powershell
# ARM64 PowerShell；固定本轮两个架构共用的版本编号
cd C:/si-web-serving
./tool/package_windows.ps1 -Architecture arm64 -ReleaseVersion 0.1.0 -BuildNumber 2

# x64 PowerShell（设置上述 PATH 和 PROCESSOR_ARCHITECTURE）
cd C:/si-x64
./tool/package_windows.ps1 -Architecture x64 -ReleaseVersion 0.1.0 -BuildNumber 2 `
  -PrebuiltWebDirectory C:/si-web-serving/apps/desktop/assets/web/release

# 合并；示例编号需替换为本次实际编号，不要日常重复使用旧 build
./tool/package_windows_universal.ps1 `
  -BuildMode release `
  -X64Package C:/si-x64/dist/windows/simultaneous-interpreter-0.1.0+2-windows-x64-release-portable.zip `
  -Arm64Package C:/si-web-serving/dist/windows/simultaneous-interpreter-0.1.0+2-windows-arm64-release-portable.zip `
  -IsccPath 'C:/Program Files/Inno Setup 7/ISCC.exe'
```

通用安装器同时兼容 x64 和 ARM64，按系统只安装选中的一套。ARM64 分支要求 Windows 11；x64 最低系统要求沿用安装模板。x64 工具链设置只影响当前 shell，不修改全局环境。

Debug 通用包同样使用 `-BuildMode debug`，输入必须是两份 debug 便携包；不能混合模式。正式包默认直接进入当前模式的内置业务 Web，不显示 Debug 开发前置页。资源缺失或 manifest 的 appMode 不匹配会拒绝加载，不回退到另一套资源。

两种模式的资源流程：`npm ci → Vite build → 校验 → 整目录替换 assets/web/<mode> → Flutter build → 清理输出 Web 根目录 → 仅复制 <mode> → 校验包内清单 → 安装器/ZIP`。旧目录先改名保留至新目录替换成功，再删除，失败可回滚；所有旧 hash 文件都被清除。同一次双架构流水线仅构建一次每种模式的 Web，通过 PrebuiltWebDirectory 安装已校验的同模式 artifact。

## 无损压缩实现

原 0.1.0+2 通用包约 89.50 MiB。每种架构的 Web 文件约 136.23 MiB（未压缩），其中 WASM 占主要部分。两个架构约 137.28 MiB 内容相同，Web 内部也存在多个路径指向相同内容的 WASM。

`tool/windows/universal_payload.ps1` 对全部文件计算 SHA-256 和长度，相同内容的安装条目统一引用同一个源文件，生成 payload-files.iss。安装时仍按架构写回原路径和文件名；同名但内容不同的 DLL/AOT 不合并。500 个安装条目对应 264 份不同内容，总重复数据约 178.93 MiB。

安装模板使用 `MergeDuplicateFiles=yes` 和 `Compression=lzma2/ultra64`、solid 压缩。64 MiB 字典会增加编译内存、安装解压内存和压缩耗时；不改变应用运行内存与文件内容。没有删除 Web 模型、WASM、图片，不修改 Web 源码，也没有使用可执行文件加壳。

优化针对下载包体积；安装后仍需完整业务资源。压缩后的安装内容应与输入包逐文件哈希相同。合并流程继续校验 PE/AOT 架构、应用版本和 Web 摘要。

```powershell
./tool/test_universal_payload.ps1
./tool/test_universal_install.ps1 `
  -InputsFile dist/windows/optimized/simultaneous-interpreter-0.1.0+2-windows-universal.inputs.json
```

安装回归会编译独立 AppId 的测试安装器，在临时目录安装并核对当前机器所选架构的全部文件，再卸载测试应用；不覆盖正式安装。

## 本次结果（2026-11-16）

| 项目 | 结果 |
| --- | --- |
| 原通用安装包 | 89.50 MiB |
| 优化后通用安装包 | 46.15 MiB |
| 节省 | 43.35 MiB，48.43% |
| 版本 / Web | 0.1.0+2 / e71289631238bd033373410a691c8ca0cb85f6f8 |
| 安装内容 | ARM64 实际安装回归：249 个文件逐一 SHA-256 相同，只安装 ARM64，测试结束已卸载 |
| 去重逻辑 | Windows PowerShell 5.1 测试通过，包含跨路径相同内容、架构选择及不同二进制不合并 |
| 输出校验 | 优化安装器 SHA-256 校验通过 |

新包位于 `dist/windows/optimized/simultaneous-interpreter-0.1.0+2-windows-universal-setup.exe`，原包保留在原目录用于比较。x64 与 ARM64 源 payload 的版本、PE/AOT 架构和 Web 摘要均在合并时重新验证；本轮实际安装测试在 ARM64 系统执行，未模拟为原生 x64 系统。

依据：[Inno 重复源合并](https://jrsoftware.org/inno-setup/documentation/topic_setup_mergeduplicatefiles.htm)、[压缩等级与内存](https://jrsoftware.org/inno-setup/documentation/topic_setup_compression.htm)。
