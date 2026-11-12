import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interpreter_localization/interpreter_localization.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_webview/interpreter_webview.dart';
import '../application/providers.dart';
import '../application/workspace_bridge.dart';

class InterpretationPage extends ConsumerStatefulWidget {
  const InterpretationPage({super.key});
  @override
  ConsumerState<InterpretationPage> createState() => _InterpretationPageState();
}

class _InterpretationPageState extends ConsumerState<InterpretationPage> {
  late final BridgeRegistry registry;
  WebBridgeSession? session;
  bool runtimeRegistered = false;
  String nativeResult = '尚未调用 JS';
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
      appBar: kReleaseMode ? null : AppBar(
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
            onPressed: session == null
                ? null
                : () async {
                    try {
                      await session!.sendToJs(
                        key: 'native.message',
                        data: {
                          'text': '你好 JS',
                          'items': [1, true, null],
                        },
                      );
                      if (mounted) setState(() => nativeResult = '已向网页发送消息');
                    } catch (error) {
                      if (mounted) setState(() => nativeResult = '$error');
                    }
                  },
            child: const Text('Flutter → JS 消息'),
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
            onPressed: session == null
                ? null
                : () async {
                    ref.read(eventCountProvider.notifier).increment();
                    try {
                      await session!.sendToJs(
                        key: 'native.counter',
                        data: {'count': ref.read(eventCountProvider)},
                      );
                    } catch (error) {
                      if (mounted) setState(() => nativeResult = '$error');
                    }
                  },
            child: Text('${strings.sendEvent} ($count)'),
          ),
        ],
      ),
      bottomNavigationBar: kReleaseMode ? null : Padding(
        padding: const EdgeInsets.all(8),
        child: Text(nativeResult),
      ),
      body: AssetWebView(
        onSessionChanged: (value) {
          final previous = session;
          if (mounted) setState(() => session = value);
          if (value != null &&
              !identical(previous, value) &&
              const bool.fromEnvironment('WINDOW_SMOKE_TEST')) {
            value.sendToJs(key: 'smoke.run').catchError((Object error) {
              debugPrint('WINDOW_SMOKE_TEST_FAILED: $error');
              return null;
            });
          }
        },
        registry: registry,
        errorText: strings.webError,
      ),
    );
  }
}
