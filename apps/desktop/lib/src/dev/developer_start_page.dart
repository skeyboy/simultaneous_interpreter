import 'package:flutter/material.dart';

class DeveloperStartPage extends StatefulWidget {
  const DeveloperStartPage({
    super.key,
    required this.onEnter,
    this.busy = false,
    this.errorText,
    this.onOpenLogs,
  });
  final VoidCallback? onOpenLogs;
  final ValueChanged<String?> onEnter;
  final bool busy;
  final String? errorText;
  @override
  State<DeveloperStartPage> createState() => _DeveloperStartPageState();
}

class _DeveloperStartPageState extends State<DeveloperStartPage> {
  final directory = TextEditingController();
  @override
  void dispose() {
    directory.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('译员同传 · 开发启动页')),
    body: Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.developer_mode, size: 48),
                const SizedBox(height: 16),
                Text('开发模式', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                const Text('指定包含 index.html 的目录，启动本地静态服务后进入应用。'),
                const SizedBox(height: 24),
                TextField(
                  key: const ValueKey('html-directory'),
                  controller: directory,
                  enabled: !widget.busy,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'HTML 目录',
                    hintText: '留空使用内置 demo，支持绝对目录路径',
                  ),
                ),
                if (widget.errorText != null) ...[
                  const SizedBox(height: 12),
                  SelectableText(
                    widget.errorText!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                if (widget.onOpenLogs != null)
                  TextButton.icon(
                    onPressed: widget.onOpenLogs,
                    icon: const Icon(Icons.article_outlined),
                    label: const Text('查看日志'),
                  ),
                FilledButton.icon(
                  key: const ValueKey('enter-business-app'),
                  onPressed: widget.busy
                      ? null
                      : () => widget.onEnter(
                          directory.text.trim().isEmpty
                              ? null
                              : directory.text.trim(),
                        ),
                  icon: widget.busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.arrow_forward),
                  label: Text(widget.busy ? '正在启动…' : '启动服务并进入应用'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
