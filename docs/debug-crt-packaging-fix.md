# Debug 安装包缺少 VCRUNTIME140_1D.dll

## 根因

0.1.0+7 Debug 包使用 Flutter 的 Debug 原生配置，主程序和 WebView 插件以 MSVC `/MDd` 链接。实际检查 x64 EXE 和插件导入表发现 `MSVCP140D.dll`、`VCRUNTIME140D.dll`、`VCRUNTIME140_1D.dll`、`ucrtbased.dll`；ARM64 也依赖 Debug CRT。Flutter 引擎和 cnativeapi.dll 没有这些依赖。

旧脚本只复制正式 VC 运行库，没有检查 Debug CRT 导入。开发机因已安装调试运行库可以运行，普通机器在进入应用代码前就会报缺 DLL。重新安装同一旧包不会改变其依赖表。

## 修复

- 打包参数保留 `--debug`，所以 Dart/Flutter 仍是 Debug/JIT，Debug Web 资源、调试菜单和日志功能保留。
- Windows CMake 识别 PACKAGED_APP=true，在启用 MSVC 前设置 CMP0091 和 `MultiThreadedDLL`，统一使用 `/MD` 正式 CRT。
- 包内 C++ 模块使用 `_ITERATOR_DEBUG_LEVEL=0`，并取消 `_DEBUG` 对 Debug CRT/STL 的选择，保证 runner、wrapper 和插件 ABI 一致；普通本地非打包 Debug 构建不改变。
- 原打包步骤继续将匹配架构的正式 VC 运行库复制到应用目录。
- 新增 `tool/windows/pe_dependencies.cjs`，扫描普通导入和延迟导入；单架构构建、暂存包及通用包都拒绝 Debug CRT 依赖，也拒绝直接夹带 Debug CRT DLL。审计结果保存为 native-dependencies.json。

这项修复不通过复制 Debug CRT 到安装包来处理。Microsoft 文档说明了 Debug CRT 的用途和分发限制：[测试机调试运行库](https://learn.microsoft.com/en-us/cpp/windows/preparing-a-test-machine-to-run-a-debug-executable?view=msvc-170)、[/MD 与 /MDd](https://learn.microsoft.com/en-us/cpp/build/reference/md-mt-ld-use-run-time-library?view=msvc-170)。CMake 配置依据：[MSVC_RUNTIME_LIBRARY](https://cmake.org/cmake/help/latest/prop_tgt/MSVC_RUNTIME_LIBRARY.html)。

## 验证方式

```powershell
node tool/test_pe_dependencies.cjs
node tool/windows/pe_dependencies.cjs C:/path/to/runner/Debug
```

审计必须对最终 x64、ARM64 payload 分别通过，再合并安装器。单元测试覆盖普通导入、延迟导入、正式 CRT、Debug CRT 文件混入和损坏 PE 输入。旧包应审计失败，新包应没有任何 Debug CRT 导入。

2026-11-16 验证：0.1.0+8 的 ARM64 14 个、x64 15 个 PE 文件全部通过审计。dumpbin 复核主程序和插件仅依赖正式 MSVCP140/VCRUNTIME140，x64 使用 VCRUNTIME140_1（无 D），匹配文件由现有正式 CRT 打包步骤带入。两个架构的真实进程启动、重启端口复用和端口冲突切换通过；x64 启动验证的 PATH 中未包含 Visual Studio 或开发工具目录。本机是 ARM64，x64 进程通过系统模拟执行，未宣称已在另一台全新物理 x64 系统验证。
