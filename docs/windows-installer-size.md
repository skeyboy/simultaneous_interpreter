# Windows 安装器压缩优化

2026-11-23 对历史包和第 28 次归档产物进行比较，仅调整安装器压缩，不修改 Web 源码、Web ZIP、Flutter 引擎、应用二进制或运行库。

| 安装器 | 字节数 | 十进制 MB |
| --- | ---: | ---: |
| 第 21 次历史包 | 63,210,477 | 63.21 |
| 第 28 次原包，lzma2/fast | 78,267,755 | 78.27 |
| 第 28 次相同内容，lzma2/ultra64 | 61,519,411 | 61.52 |

相同内容重新压缩减少 16,748,344 字节（21.40%），也低于第 21 次历史包。安装后占用不变，因为没有裁剪功能或依赖。

## 体积增长与处理依据

第 21 次两套架构的非 Web 文件合计 71,992,724 字节，第 28 次为 72,847,078 字节，仅增加 854,354 字节。Flutter 引擎和主要原生依赖大小相同，主要变化为应用 AOT 和窗口程序。

历史包以展开文件形式参与外层压缩和内容去重，新包将 Web 封装在 ZIP 内。只检查 ZIP 元数据和压缩字节哈希，发现其中有 4 个重复片段，重复压缩数据合计 11,624,134 字节。这些跨文件的重复内容被包在 ZIP 中后，外层逐文件去重无法直接识别。原流水线对 Release 和 Debug 都指定 fast；其默认字典仅 32 KiB，难以利用相隔较远的大段重复数据。

Release 改用已有的 release 压缩档位 `lzma2/ultra64`，默认字典 64 MiB，保留 solid 压缩及跨架构内容去重。大字典能够跨越这些距离利用重复字节；不需要重写或解压 Web ZIP，也不必删除依赖。Debug 继续使用 fast。单架构与 universal 的主流水线策略一致。

字典默认值及内存开销见 [Inno Setup 官方说明](https://jrsoftware.org/ishelp/topic_setup_lzmadictionarysize.htm)和[压缩参数说明](https://jrsoftware.org/ishelp/topic_setup_compression.htm)。本机 Inno Setup 7.1.1 对同一内容的压缩耗时从约 6.3 秒增至约 36 秒；ultra64 解压字典约需 64 MiB 内存。

## 验证

- 使用第 28 次归档的两份便携 ZIP 重新封装，版本保持 2.3.8+27，不重新构建 Flutter 或 Web。
- 对重新封装的 x64 34 个文件、ARM64 33 个文件逐一比对输入 ZIP 的 SHA-256，全部相同，包括 Web ZIP。
- 隔离 AppId 的 ARM64 安装、33 个安装文件哈希、仅安装选中架构及卸载验证通过。
- 输入来源、跨构建拒绝、篡改拒绝和 universal 内容去重回归通过。
- x64 文件内容已逐一验证；本次未在独立 x64 设备执行安装。

本地瘦身产物位于工作区 `dist/windows/size-optimized/`，附 SHA-256。详细数字与哈希见 [实测记录](windows-installer-size-verification.json)。原第 28 次 Jenkins 归档仍保留原始安装器，后续构建采用新的 Release 压缩策略。
