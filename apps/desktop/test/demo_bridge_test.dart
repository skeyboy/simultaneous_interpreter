import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_windows/flutter_inappwebview_windows.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_core/interpreter_core.dart';
import 'package:interpreter_interpretation/interpreter_interpretation.dart';
import 'package:interpreter_localization/interpreter_localization.dart';
import 'package:interpreter_logging/logging.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:simultaneous_interpreter/src/dev/demo_bridge.dart';

class _Info implements AppInfo {
  @override
  String get name => 'demo';
  @override
  String get platform => 'windows';
}

class _Windows implements DesktopWindows {
  @override
  Future<Map<String, Object?>> getState() async => {'alwaysOnTop': false};
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Logger extends AppLogger {
  final entries = <String>[];
  @override
  void write(
    String level,
    String message, {
    String source = 'app',
    Object? data,
    Object? error,
    StackTrace? stackTrace,
  }) {
    entries.add('$source:$message');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'app demo installs annotated APIs, preserves isolation and logging',
    () async {
      final logger = _Logger();
      final registry = createDemoRegistry(
        appInfo: _Info(),
        windows: _Windows(),
        logger: logger,
      );
      addTearDown(registry.dispose);
      expect(registry.names, [
        'interpreterBridge',
        'windowBridge',
        'logBridge',
        'echoBridge',
        if (const bool.fromEnvironment('WINDOW_SMOKE_TEST')) 'smokeBridge',
        'shortcutBridge',
        if (const bool.fromEnvironment('WINDOW_LIFECYCLE_SMOKE_TEST'))
          'runtimeBridge',
        'getFlutterVersion',
        'appUpdate',
        'interpreterSetShortcuts',
      ]);
      expect(
        (await registry.dispatch('interpreterBridge', {
          'key': 'app.info',
        }))['result'],
        {'name': 'demo', 'platform': 'windows'},
      );
      expect(
        (await registry.dispatch('windowBridge', {
          'key': 'window.getState',
        }))['result'],
        {'alwaysOnTop': false},
      );
      expect(
        ((await registry.dispatch('logBridge', {
              'key': 'window.getState',
            }))['error']
            as Map)['code'],
        'METHOD_NOT_FOUND',
      );
      expect(await registry.dispatch('logBridge', {'key': 'log.write'}), {
        'ok': true,
        'result': null,
      });
      expect(
        (await registry.dispatch('echoBridge', {
          'key': 'invoke',
          'data': [
            null,
            {'text': '中文'},
          ],
        }))['result'],
        [
          null,
          {'text': '中文'},
        ],
      );
      expect(
        logger.entries,
        contains(startsWith('bridge.windowBridge:window.getState OK')),
      );
      expect(
        logger.entries.where(
          (entry) => entry.startsWith('bridge.logBridge:log.write'),
        ),
        isEmpty,
      );
    },
  );

  testWidgets(
    'toolbar installs, removes and reinstalls generated demo bindings',
    (tester) async {
      tester.view.physicalSize = const Size(1800, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      WindowsInAppWebViewPlatform.registerWith();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      for (final name in [
        'com.pichillilorenzo/flutter_inappwebview_manager',
        'com.pichillilorenzo/custom_platform_view_42_events',
        'com.pichillilorenzo/custom_platform_view_42',
        'com.pichillilorenzo/flutter_inappwebview_42',
      ]) {
        messenger.setMockMethodCallHandler(
          MethodChannel(name),
          (call) async => call.method == 'createInAppWebView' ? 42 : null,
        );
        addTearDown(
          () => messenger.setMockMethodCallHandler(MethodChannel(name), null),
        );
      }
      final registry = createDemoRegistry(
        appInfo: _Info(),
        windows: _Windows(),
      );
      registry.unregister('runtimeBridge');
      final changes = <String>[];
      final subscription = registry.changes.listen(
        (event) => changes.add('${event.name}:${event.added}'),
      );
      addTearDown(subscription.cancel);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appInfoProvider.overrideWithValue(_Info()),
            desktopWindowsProvider.overrideWithValue(_Windows()),
          ],
          child: TranslationProvider(
            child: MaterialApp(
              home: InterpretationPage(
                registryFactory: (_, _) => registry,
                runtimeBindings: DemoRuntimeModuleBindings(
                  demoRuntimeApi: DemoRuntimeApi(),
                ),
              ),
            ),
          ),
        ),
      );
      final initialLocale = LocaleSettings.currentLocale;
      addTearDown(() => LocaleSettings.setLocale(initialLocale));
      await tester.runAsync(
        () => registry.dispatchJavaScriptHandler('changeLang', ['en']),
      );
      await tester.pump();
      expect(find.text('Interpretation workspace'), findsOneWidget);
      await tester.runAsync(
        () => registry.dispatchJavaScriptHandler('changeLang', [
          ['zh-CN'],
        ]),
      );
      await tester.pump();
      expect(find.text('同传工作台'), findsOneWidget);
      for (var cycle = 0; cycle < 2; cycle++) {
        await tester.tap(find.byTooltip('注册 runtimeBridge'));
        await tester.pump();
        final response = await registry.dispatch('runtimeBridge', {
          'key': 'invoke',
          'data': [null, '中文'],
        });
        expect(response, {
          'ok': true,
          'result': {
            'handlerName': 'runtimeBridge',
            'data': [null, '中文'],
          },
        });
        await tester.tap(find.byTooltip('移除 runtimeBridge'));
        await tester.pump();
        expect(
          ((await registry.dispatch('runtimeBridge', {
                'key': 'invoke',
              }))['error']
              as Map)['code'],
          'HANDLER_NOT_FOUND',
        );
      }
      expect(changes, [
        'interpreterSetPinned:true',
        'interpreterSetWindowSize:true',
        'changeLang:true',
        'runtimeBridge:true',
        'runtimeBridge:false',
        'runtimeBridge:true',
        'runtimeBridge:false',
      ]);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(
        ((await registry.dispatch('echoBridge', {'key': 'invoke'}))['error']
            as Map)['code'],
        'BRIDGE_CLOSED',
      );
    },
  );

  testWidgets(
    'annotated lifecycle callback retains pending request and timeout',
    (tester) async {
      final logger = _Logger();
      final registry = BridgeRegistry();
      addTearDown(registry.dispose);
      DemoLifecycleModuleBindings(
        demoLifecycleApi: DemoLifecycleApi(logger),
      ).registerInto(registry);
      final response = registry.dispatch('runtimeBridge', {
        'key': 'invoke',
        'data': {'token': 'test'},
      });
      await tester.pump();
      expect(logger.entries, ['smoke:lifecycle-request-pending']);
      await tester.pump(const Duration(seconds: 16));
      expect(((await response)['error'] as Map)['code'], 'TIMEOUT');
      await tester.pump(const Duration(seconds: 15));
    },
  );
}
