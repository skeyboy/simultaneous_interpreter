import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interpreter_localization/interpreter_localization.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_webview/interpreter_webview.dart';
import '../application/providers.dart';
import '../application/workspace_bridge.dart';
import '../demo/window_smoke_test.dart';
import '../demo/handler_smoke_test.dart';

class InterpretationPage extends ConsumerStatefulWidget {
  const InterpretationPage({super.key});
  @override
  ConsumerState<InterpretationPage> createState() => _InterpretationPageState();
}

class _InterpretationPageState extends ConsumerState<InterpretationPage> {
  late final BridgeRegistry registry;
  WebBridgeSession? session;
  bool runtimeRegistered = false;
  BridgeClient? client;
  String nativeResult = '尚未调用 JS';
  Future<void> Function(String, Object?)? emit;
  @override
  void initState() {
    super.initState();
    registry = createWorkspaceRegistry(
      appInfo: ref.read(appInfoProvider),
      windows: ref.read(desktopWindowsProvider),
    );
  }

  @override
  void dispose() {
    registry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = Translations.of(context);
    final count = ref.watch(eventCountProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.workspaceTitle),
        actions: [
          IconButton(
            tooltip: runtimeRegistered
                ? '移除 runtimeBridge'
                : '注册 runtimeBridge',
            icon: Icon(
              runtimeRegistered ? Icons.extension_off : Icons.extension,
            ),
            onPressed: () {
              if (runtimeRegistered)
                registry.unregister('runtimeBridge');
              else
                registry.registerCallback(
                  'runtimeBridge',
                  (params) => {'handlerName': 'runtimeBridge', 'data': params},
                );
              setState(() => runtimeRegistered = !runtimeRegistered);
            },
          ),
          IconButton(
            tooltip: '验证多 handler 双向通信',
            icon: const Icon(Icons.sync_alt),
            onPressed: session == null
                ? null
                : () async {
                    try {
                      final report = await verifyHandlerSessions(
                        session!,
                        registry,
                      );
                      if (mounted) setState(() => nativeResult = '$report');
                    } catch (error) {
                      if (mounted) setState(() => nativeResult = '$error');
                    }
                  },
          ),
          IconButton(
            tooltip: '查看日志',
            icon: const Icon(Icons.article_outlined),
            onPressed: () async {
              try {
                await ref.read(desktopWindowsProvider).openLogs();
              } catch (error) {
                if (mounted) setState(() => nativeResult = '打开日志失败: $error');
              }
            },
          ),
          TextButton(
            onPressed: client == null
                ? null
                : () async {
                    try {
                      final result = await client!.call('web.echo', {
                        'session': {
                          'text': '你好 JS',
                          'segments': [1, true, null],
                        },
                      });
                      final empty = await client!.call('web.empty');
                      if (mounted)
                        setState(
                          () => nativeResult = 'JS 返回: $result / 空返回: $empty',
                        );
                    } catch (e) {
                      if (mounted) setState(() => nativeResult = '调用失败: $e');
                    }
                  },
            child: const Text('Flutter → JS 请求'),
          ),
          TextButton(
            onPressed: emit == null
                ? null
                : () async {
                    try {
                      await emit!('native.empty', null);
                    } catch (e) {
                      if (mounted) setState(() => nativeResult = '$e');
                    }
                  },
            child: const Text('发送空事件'),
          ),
          TextButton(
            onPressed: () => LocaleSettings.setLocale(
              LocaleSettings.currentLocale == AppLocale.en
                  ? AppLocale.zhCn
                  : AppLocale.en,
            ),
            child: const Text('中文 / English'),
          ),
          TextButton(
            onPressed: emit == null
                ? null
                : () async {
                    ref.read(eventCountProvider.notifier).increment();
                    try {
                      await emit!('native.counter', {
                        'count': ref.read(eventCountProvider),
                      });
                    } catch (error) {
                      if (mounted) setState(() => nativeResult = '$error');
                    }
                  },
            child: Text('${strings.sendEvent} ($count)'),
          ),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(8),
        child: Text(nativeResult),
      ),
      body: AssetWebView(
        onSessionChanged: (value) {
          final previous = client;
          final current =
              value?.endpoints[BridgeRegistry.defaultHandlerName]?.client;
          if (mounted)
            setState(() {
              session = value;
              client = current;
              emit = value?.endpoints[BridgeRegistry.defaultHandlerName]?.emit;
            });
          if (current != null && !identical(previous, current)) {
            if (const bool.fromEnvironment('WINDOW_LIFECYCLE_SMOKE_TEST')) {
              current
                  .call('web.lifecycleRequest')
                  .catchError((Object _) => null);
            }
            if (const bool.fromEnvironment('WINDOW_SMOKE_TEST')) {
              verifyHandlerSessions(value!, registry)
                  .then((report) {
                    debugPrint('HANDLER_SMOKE_TEST: $report');
                  })
                  .catchError((Object error) {
                    debugPrint('HANDLER_SMOKE_TEST_FAILED: $error');
                  });
            }
            runWindowSmokeTest(current, ref.read(desktopWindowsProvider));
          }
        },
        registry: registry,
        errorText: strings.webError,
      ),
    );
  }
}
