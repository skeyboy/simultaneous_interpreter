import 'dart:async';
import 'package:flutter/material.dart';
import 'app_logger.dart';
import 'log_buffer.dart';

class LogViewerPage extends StatefulWidget {
  const LogViewerPage({super.key, required this.logger});
  final AppLogger logger;
  @override
  State<LogViewerPage> createState() => _LogViewerPageState();
}

class _LogViewerPageState extends State<LogViewerPage> {
  Timer? timer;
  final buffer = LogBuffer();
  String search = '';
  String level = 'all';
  String? failure;
  bool paused = false;
  bool loading = false;
  @override
  void initState() {
    super.initState();
    refresh();
    timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!paused) refresh();
    });
  }

  Future<void> refresh() async {
    if (loading) return;
    loading = true;
    try {
      final entries = await widget.logger.read(afterSequence: buffer.cursor);
      if (mounted && !paused && (entries.isNotEmpty || failure != null))
        setState(() {
          buffer.append(entries);
          failure = null;
        });
    } catch (error) {
      if (mounted) setState(() => failure = '日志读取失败：$error');
    } finally {
      loading = false;
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = buffer.visible(search: search, level: level);
    return Scaffold(
      appBar: AppBar(
        title: const Text('译员同传 · 日志'),
        actions: [
          TextButton(
            onPressed: () {
              setState(() => paused = !paused);
              if (!paused) refresh();
            },
            child: Text(paused ? '继续' : '暂停'),
          ),
          TextButton(
            onPressed: () => setState(buffer.clear),
            child: const Text('清空显示'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('log-search'),
                    decoration: const InputDecoration(
                      labelText: '搜索消息、来源或窗口 ID',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) => setState(() => search = value),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: level,
                  items: [
                    const DropdownMenuItem(value: 'all', child: Text('全部级别')),
                    for (final value in AppLogger.levels)
                      DropdownMenuItem(
                        value: value,
                        child: Text(value.toUpperCase()),
                      ),
                  ],
                  onChanged: (value) => setState(() => level = value ?? 'all'),
                ),
              ],
            ),
          ),
          if (failure != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                failure!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('显示 ${visible.length} 条 · 缓存最多 1000 条 · 最新在前'),
            ),
          ),
          const Divider(),
          Expanded(
            child: visible.isEmpty
                ? const Center(child: Text('暂无匹配日志'))
                : ListView.builder(
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final row = visible[index];
                      final color = row['level'] == 'error'
                          ? Colors.red
                          : row['level'] == 'warning'
                          ? Colors.orange.shade800
                          : null;
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: SelectableText(
                          '${row['time']} [${row['level']}] [${row['source']}] 窗口 ${row['windowId']}  ${row['message']}'
                          '${row['data'] == null ? '' : '\n${row['data']}'}'
                          '${row['error'] == null ? '' : '\n${row['error']}'}'
                          '${row['stackTrace'] == null ? '' : '\n${row['stackTrace']}'}',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13,
                            color: color,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
