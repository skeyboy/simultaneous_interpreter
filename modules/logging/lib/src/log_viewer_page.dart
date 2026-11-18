import 'package:interpreter_localization/interpreter_localization.dart';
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
      if (mounted) setState(() => failure = '$error');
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
    final strings = Translations.of(context);
    final visible = buffer.visible(search: search, level: level);
    return Scaffold(
      appBar: AppBar(
        title: Text(AppBranding.inText(strings.logs.title, strings.appTitle)),
        actions: [
          TextButton(
            onPressed: () {
              setState(() => paused = !paused);
              if (!paused) refresh();
            },
            child: Text(paused ? strings.logs.resume : strings.logs.pause),
          ),
          TextButton(
            onPressed: () => setState(buffer.clear),
            child: Text(strings.logs.clear),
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
                    decoration: InputDecoration(
                      labelText: strings.logs.search,
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) => setState(() => search = value),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: level,
                  items: [
                    DropdownMenuItem(
                      value: 'all',
                      child: Text(strings.logs.allLevels),
                    ),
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
                strings.logs.readFailed(error: failure!),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(strings.logs.summary(count: visible.length)),
            ),
          ),
          const Divider(),
          Expanded(
            child: visible.isEmpty
                ? Center(child: Text(strings.logs.empty))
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
                          '${row['time']} [${row['level']}] [${row['source']}] ${strings.logs.window} ${row['windowId']}  ${row['message']}'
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
