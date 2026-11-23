import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_windows/flutter_inappwebview_windows.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_webview/interpreter_webview.dart';
import 'package:interpreter_webview/src/web_context_menu.dart';
import 'package:interpreter_localization/interpreter_localization.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'failed main documents stay closed until a successful navigation',
    (tester) async {
      await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.zhCn));
      addTearDown(() => LocaleSettings.setLocale(AppLocale.en));
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      WindowsInAppWebViewPlatform.registerWith();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final scripts = <String>[];
      var refreshes = 0;
      var urlReads = 0;
      String? currentUrl = 'https://example.com/start';
      Completer<String?>? pendingUrl;
      var creations = 0;
      var transparentBeforeNavigation = false;
      final creationArguments = <Map>[];
      var failRefresh = false;
      var nativeCanBack = false;
      Map<String, Object?>? nativeHistory;
      var nativeBackCalls = 0;
      String? systemMicrophoneStatus = 'allowed';
      var settingsOpened = 0;
      final savedMicrophoneGrants = <String>{};
      var failPermissionStore = false;
      Object? recordingSettings;
      Completer<Object?>? pendingSettings;
      var storageReads = 0;
      var failStorage = false;
      const windowsChannel = MethodChannel('interpreter/windows');
      messenger.setMockMethodCallHandler(windowsChannel, (call) async {
        if (call.method == 'microphone.accessStatus') {
          if (systemMicrophoneStatus == null) throw MissingPluginException();
          return systemMicrophoneStatus;
        }
        if (call.method == 'microphone.openSettings') settingsOpened++;
        if (call.method == 'microphone.hasGrant') {
          if (failPermissionStore) {
            throw PlatformException(code: 'PERMISSION_STORE_FAILED');
          }
          return savedMicrophoneGrants.contains(call.arguments);
        }
        if (call.method == 'microphone.rememberGrant') {
          savedMicrophoneGrants.add(call.arguments as String);
        }
        if (call.method == 'microphone.revokeGrant') {
          savedMicrophoneGrants.remove(call.arguments);
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(windowsChannel, null),
      );
      final loadedUrls = <String>[];
      final originalContentUri = DesktopWebRuntime.contentUri;
      DesktopWebRuntime.contentUri = Uri.parse('https://example.com/start');
      addTearDown(() => DesktopWebRuntime.contentUri = originalContentUri);
      final functionCalls = <Map>[];
      String? functionError;
      for (final name in [
        'com.pichillilorenzo/flutter_inappwebview_manager',
        'com.pichillilorenzo/custom_platform_view_42_events',
        'com.pichillilorenzo/custom_platform_view_42',
        'com.pichillilorenzo/flutter_inappwebview_42',
      ]) {
        messenger.setMockMethodCallHandler(MethodChannel(name), (call) async {
          if (call.method == 'createInAppWebView') {
            creations++;
            creationArguments.add(call.arguments as Map);
          }
          if (call.method == 'getUrl') {
            urlReads++;
            if (pendingUrl != null) return pendingUrl.future;
            return currentUrl;
          }
          if (call.method == 'canGoBack') return nativeCanBack;
          if (call.method == 'getCopyBackForwardList') return nativeHistory;
          if (call.method == 'goBack') {
            nativeBackCalls++;
            return null;
          }
          if (call.method == 'setSettings') {
            expect(
              (call.arguments as Map)['settings']['disableContextMenu'],
              true,
            );
            expect(
              (call.arguments
                  as Map)['settings']['useShouldOverrideUrlLoading'],
              true,
            );
            transparentBeforeNavigation =
                (call.arguments as Map)['settings']['transparentBackground'] ==
                true;
          }
          if (call.method == 'loadUrl') {
            if (Platform.isWindows) expect(transparentBeforeNavigation, true);
            refreshes++;
            loadedUrls.add(
              (call.arguments as Map)['urlRequest']['url'] as String,
            );
            if (failRefresh) throw PlatformException(code: 'REFRESH_FAILED');
          }
          if (call.method == 'reload') {
            refreshes++;
            loadedUrls.add(currentUrl!);
            if (failRefresh) throw PlatformException(code: 'REFRESH_FAILED');
          }
          expectSync([
            'loadFile',
            'loadData',
          ], isNot(contains(call.method)));
          if (call.method == 'evaluateJavascript') {
            final source = (call.arguments as Map)['source'] as String;
            if (source.contains("localStorage.getItem('recordinginitData')")) {
              storageReads++;
              if (failStorage) throw PlatformException(code: 'STORAGE_BLOCKED');
              if (pendingSettings != null) return pendingSettings.future;
              return recordingSettings;
            }
            scripts.add(source);
          }
          if (call.method == 'callAsyncJavaScript') {
            functionCalls.add(call.arguments as Map);
            return jsonEncode({
              'value': {'called': true},
              'error': functionError,
            });
          }
          return call.method == 'createInAppWebView' ? 42 : null;
        });
        addTearDown(
          () => messenger.setMockMethodCallHandler(MethodChannel(name), null),
        );
      }
      Future<dynamic> event(
        String method,
        Map<String, Object?> arguments, {
        bool pump = true,
      }) async {
        final done = Completer<dynamic>();
        messenger.handlePlatformMessage(
          'com.pichillilorenzo/flutter_inappwebview_42',
          const StandardMethodCodec().encodeMethodCall(
            MethodCall(method, arguments),
          ),
          (reply) {
            try {
              done.complete(
                reply == null
                    ? null
                    : const StandardMethodCodec().decodeEnvelope(reply),
              );
            } catch (error, stack) {
              done.completeError(error, stack);
            }
          },
        );
        final result = await done.future;
        if (pump) await tester.pumpAndSettle();
        return result;
      }

      final registry = BridgeRegistry()
        ..registerCallback('echoBridge', (params) => params);
      addTearDown(registry.dispose);
      WebBridgeSession? session;
      WebBridgeSession? documentSession;
      final delivered = <WebBridgeSession?>[];
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            home: AssetWebView(
              registry: registry,
              errorText: 'load failed',
              onSessionChanged: (value) {
                session = value;
                delivered.add(value);
              },
              onDocumentSessionChanged: (value) => documentSession = value,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (Platform.isWindows) {
        expect(
          creationArguments.single['initialSettings']['disableContextMenu'],
          true,
        );
        expect(creationArguments.single['initialUrlRequest'], isNull);
        expect(creationArguments.single['initialFile'], isNull);
        expect(loadedUrls, ['https://example.com/start']);
        // DOM events must open the same host menu without a Flutter pointer
        // event. This path is registered regardless of Debug/Release.
        await event('onCallJsHandler', {
          'handlerName': webContextMenuHandlerName,
          'args': jsonEncode([
            {'x': 100, 'y': 100},
          ]),
        });
        final menuEntries = find.byWidgetPredicate(
          (widget) => widget is PopupMenuItem,
        );
        expect(menuEntries, findsNWidgets(2));
        expect(find.text('刷新'), findsOneWidget);
        expect(find.text('返回'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(menuEntries, findsNothing);
        await event('onCallJsHandler', {
          'handlerName': webContextMenuHandlerName,
          'args': jsonEncode([
            {'x': -1, 'y': 100},
          ]),
        });
        expect(menuEntries, findsNothing);
        currentUrl = 'https://untrusted.example/';
        await event('onCallJsHandler', {
          'handlerName': webContextMenuHandlerName,
          'args': jsonEncode([
            {'x': 100, 'y': 100},
          ]),
        });
        expect(menuEntries, findsNothing);
        currentUrl = 'https://example.com/start';
        expect(
          creationArguments.single['initialSettings']['transparentBackground'],
          false,
        );
        Future<void> pageBackground(Object rgb) async {
          await event('onCallJsHandler', {
            'handlerName': '__interpreterWebBackground',
            'args': jsonEncode([rgb]),
          });
        }

        final underlay = find
            .descendant(
              of: find.byType(AssetWebView),
              matching: find.byType(ColoredBox),
            )
            .first;
        await pageBackground(0x1b1d29);
        expect(
          tester.widget<ColoredBox>(underlay).color,
          const Color(0xff1b1d29),
        );
        await pageBackground(0xffffff);
        expect(tester.widget<ColoredBox>(underlay).color, Colors.white);
        await pageBackground('invalid');
        await pageBackground(-1);
        expect(tester.widget<ColoredBox>(underlay).color, Colors.white);
        await pageBackground(0x1b1d29);
        refreshes = 0;
        loadedUrls.clear();
      }
      final menu = tester.widget<WebContextMenu>(find.byType(WebContextMenu));
      nativeCanBack = true;
      nativeHistory = {
        'currentIndex': 1,
        'list': [
          {'url': 'about:blank', 'index': 0},
          {'url': 'https://example.com/start', 'index': 1},
        ],
      };
      await tester.runAsync(() async {
        expect(await menu.canGoBack(), false);
      });
      nativeHistory = {
        'currentIndex': 1,
        'list': [
          {'url': 'https://example.com/previous', 'index': 0},
          {'url': 'https://example.com/start', 'index': 1},
        ],
      };
      await tester.runAsync(() async {
        expect(await menu.canGoBack(), true);
        await menu.onBack();
        expect(nativeBackCalls, 1);
        nativeCanBack = false;
        expect(await menu.canGoBack(), false);
        await menu.onBack();
        expect(nativeBackCalls, 1);
      });
      nativeHistory = null;
      final userScripts =
          creationArguments.single['initialUserScripts'] as List;
      final environmentScripts = userScripts
          .where(
            (script) => (script as Map)['groupName'] == 'windows-flutter-env',
          )
          .toList();
      if (Platform.isWindows) {
        // Installed before navigation even when window dragging is disabled.
        final environment = environmentScripts.single as Map;
        expect(environment['injectionTime'], 0); // AT_DOCUMENT_START
        expect(environment['forMainFrameOnly'], true);
        expect(
          environment['source'],
          contains('window.__IS_WINDOWS_FLUTTER__ = true;'),
        );
        expect(
          environment['source'],
          contains('window.IS_WINDOWS_FLUTTER = true;'),
        );
      } else {
        expect(environmentScripts, isEmpty);
      }
      Future<Map> permission(
        String origin,
        List<int> resources, {
        bool? decision,
      }) async {
        final reply = event('onPermissionRequest', {
          'origin': origin,
          'resources': resources,
        }, pump: false);
        if (decision != null) {
          await tester.pumpAndSettle();
          expect(find.text('麦克风授权'), findsOneWidget);
          expect(find.textContaining(origin), findsOneWidget);
          await tester.tap(find.text(decision ? '允许' : '拒绝'));
          await tester.pumpAndSettle();
        }
        return (await reply) as Map;
      }

      // Real Windows payloads use integer resources, not Android strings.
      // The page can request audio before onLoadStop and never call changeLang.
      recordingSettings = '{"setlocale":"en-US"}';
      final switchingPermission = permission('https://example.com', [1]);
      await tester.pumpAndSettle();
      expect(storageReads, 1);
      expect(LocaleSettings.currentLocale, AppLocale.en);
      expect(find.text('Microphone permission'), findsOneWidget);
      expect(find.text('Allow'), findsOneWidget);
      expect(
        find.textContaining('https://example.com\nRequests microphone access'),
        findsOneWidget,
      );
      expect(find.text('麦克风授权'), findsNothing);
      await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.zhCn));
      await tester.pumpAndSettle();
      expect(find.text('麦克风授权'), findsOneWidget);
      await tester.tap(find.text('拒绝'));
      await tester.pumpAndSettle();
      expect((await switchingPermission)['action'], 0);
      // An SPA may update its stored preference without reloading the page.
      recordingSettings = '{"setlocale":"zh-CN"}';
      expect(
        (await permission('https://example.com', [
          1,
        ], decision: false))['action'],
        0,
      );
      expect(
        (await permission('https://example.com', [
          1,
        ], decision: false))['action'],
        0,
      );
      expect((await permission('https://example.com', [2]))['action'], 0);
      expect((await permission('https://other.example', [1]))['action'], 0);
      expect((await permission('https://example.com:444', [1]))['action'], 0);
      expect((await permission('https://example.com', [1, 2]))['action'], 0);
      expect((await permission('https://example.com', []))['action'], 0);
      expect((await permission('https://example.com', [1, 1]))['action'], 0);
      // Missing, malformed, unsupported and inaccessible settings keep the
      // current host language and still require an explicit user decision.
      for (final settings in [null, '{', '[]', '{"setlocale":"it"}']) {
        recordingSettings = settings;
        expect(
          (await permission('https://example.com', [
            1,
          ], decision: false))['action'],
          0,
        );
        expect(LocaleSettings.currentLocale, AppLocale.zhCn);
      }
      failStorage = true;
      expect(
        (await permission('https://example.com', [
          1,
        ], decision: false))['action'],
        0,
      );
      failStorage = false;
      recordingSettings = null;
      // Resource loading and regional aliases must also work for the newly
      // added languages, including the traditional Chinese permission copy.
      await tester.runAsync(() => AppLocale.zhTw.build());
      recordingSettings = '{"setlocale":"zh-Hant-TW"}';
      final traditional = permission('https://example.com', [1]);
      await tester.pumpAndSettle();
      expect(LocaleSettings.currentLocale, AppLocale.zhTw);
      expect(find.text(t.microphonePermission.title), findsOneWidget);
      expect(find.text(t.microphonePermission.deny), findsOneWidget);
      await tester.tap(find.text(t.microphonePermission.deny));
      await tester.pumpAndSettle();
      expect((await traditional)['action'], 0);
      await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.zhCn));
      recordingSettings = null;

      // A stalled storage query must not block the permission flow forever,
      // and a late reply cannot replace the retained locale.
      pendingSettings = Completer<Object?>();
      final timedOutLanguage = permission('https://example.com', [1]);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('麦克风授权'), findsOneWidget);
      pendingSettings.complete('{"setlocale":"en"}');
      pendingSettings = null;
      await tester.pumpAndSettle();
      expect(LocaleSettings.currentLocale, AppLocale.zhCn);
      await tester.tap(find.text('拒绝'));
      await tester.pumpAndSettle();
      expect((await timedOutLanguage)['action'], 0);
      // Duplicate requests share a single host decision, without auto-granting.
      final duplicateA = permission('https://example.com', [1]);
      final duplicateB = permission('https://example.com', [1]);
      await tester.pumpAndSettle();
      expect(find.text('麦克风授权'), findsOneWidget);
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(find.text('麦克风授权'), findsOneWidget);
      await tester.tap(find.text('拒绝'));
      await tester.pumpAndSettle();
      expect((await duplicateA)['action'], 0);
      expect((await duplicateB)['action'], 0);

      final escaped = permission('https://example.com', [1]);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect((await escaped)['action'], 0);
      expect(find.text('麦克风授权'), findsNothing);

      final navigated = permission('https://example.com', [1]);
      await tester.pumpAndSettle();
      await event('onLoadStart', {'url': currentUrl});
      await tester.pumpAndSettle();
      expect((await navigated)['action'], 0);
      expect(find.text('麦克风授权'), findsNothing);

      final expired = permission('https://example.com', [1]);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 60));
      await tester.pumpAndSettle();
      expect((await expired)['action'], 0);

      for (final deniedStatus in ['deniedByUser', 'deniedBySystem']) {
        systemMicrophoneStatus = deniedStatus;
        final blocked = permission('https://example.com', [1]);
        await tester.pumpAndSettle();
        expect(find.text('麦克风访问受限'), findsOneWidget);
        expect(find.text('允许'), findsNothing);
        await tester.tap(find.text('系统麦克风设置'));
        await tester.pumpAndSettle();
        expect((await blocked)['action'], 0);
      }
      expect(settingsOpened, 2);
      // An unavailable advisory API must still require a user decision.
      systemMicrophoneStatus = null;
      expect(
        (await permission('https://example.com', [
          1,
        ], decision: false))['action'],
        0,
      );
      systemMicrophoneStatus = 'allowed';
      currentUrl = 'https://other.example/live';
      expect((await permission('https://example.com', [1]))['action'], 0);
      DesktopWebRuntime.contentUri = Uri.parse('http://192.168.0.15:8081');
      currentUrl = 'http://192.168.0.15:8081/live';
      expect((await permission('http://192.168.0.15:8081', [1]))['action'], 0);
      DesktopWebRuntime.contentUri = Uri.parse('http://localhost:8081');
      currentUrl = 'http://localhost:8081/live';
      expect(
        (await permission('http://localhost:8081', [
          1,
        ], decision: true))['action'],
        1,
      );
      DesktopWebRuntime.contentUri = Uri.parse('https://example.com/start');
      currentUrl = 'https://example.com/start';
      pendingUrl = Completer<String?>();
      final stalePermission = permission('https://example.com', [1]);
      await tester.pump();
      await event('onLoadStart', {'url': currentUrl});
      pendingUrl.complete(currentUrl);
      expect((await stalePermission)['action'], 0);
      pendingUrl = null;
      urlReads = 0;
      const page = {'url': 'http://127.0.0.1/index.html'};
      await event('onLoadStart', page);
      expect(session, isNull);
      expect(documentSession, isNotNull);
      final earlyDocument = documentSession!;
      await earlyDocument.sendToJs(key: 'before-load-stop');
      expect(scripts.single, contains('before-load-stop'));
      scripts.clear();
      await tester.runAsync(() => AppLocale.ja.build());
      recordingSettings = '{"setlocale":"ja-JP"}';
      await event('onLoadStop', page);
      expect(session, isNotNull);
      expect(LocaleSettings.currentLocale, AppLocale.ja);
      // A stale storage read must not change the language after navigation.
      await event('onLoadStart', page);
      await expectLater(earlyDocument.sendToJs(key: 'stale'), throwsStateError);
      pendingSettings = Completer<Object?>();
      final staleLanguage = event('onLoadStop', page, pump: false);
      await tester.pump();
      await event('onLoadStart', page);
      pendingSettings.complete('{"setlocale":"en"}');
      pendingSettings = null;
      await staleLanguage;
      expect(LocaleSettings.currentLocale, AppLocale.ja);
      expect(session, isNull);
      recordingSettings = '{"setlocale":"zh-CN"}';
      await event('onLoadStop', page);
      expect(LocaleSettings.currentLocale, AppLocale.zhCn);
      recordingSettings = null;
      registry.registerRawCallback('raw.demo', (args) => args);
      await tester.pump();
      final rawArgs = [
        null,
        {'text': '中文'},
        'file.txt',
      ];
      final rawReply = await event('onCallJsHandler', {
        'handlerName': 'raw.demo',
        'args': jsonEncode(rawArgs),
      });
      expect(jsonDecode(rawReply as String), rawArgs);
      expect(
        await session!.callJsFunction('example.update', arguments: rawArgs),
        {'called': true},
      );
      expect(jsonDecode(functionCalls.single['arguments'] as String), {
        'path': ['example', 'update'],
        'args': rawArgs,
      });
      functionError = 'JavaScript function unavailable: missing';
      await expectLater(session!.callJsFunction('missing'), throwsStateError);
      functionError = null;
      final old = session!;
      await session!.sendToJs(
        key: 'native.test',
        data: {
          'text': "中文 '",
          'items': [null, true],
        },
      );
      expect(scripts.single, contains("new CustomEvent('receiveFlutter'"));
      expect(scripts.single, contains('"key":"native.test"'));
      expect(scripts.single, contains('"items":[null,true]'));
      expect(scripts.single, isNot(contains('interpreterBridge.receive')));
      await event('onLoadStop', page);
      expect(identical(session!, old), true);
      final notifications = delivered.length;
      registry.registerCallback('temporary', (_) => null);
      registry.unregister('temporary');
      await tester.pump();
      expect(delivered.length, notifications + 1);
      expect(identical(session!, old), true);
      await event('onReceivedHttpError', {
        'request': {...page, 'isForMainFrame': false},
        'errorResponse': {'statusCode': 404},
      });
      expect(session, isNotNull);
      await event('onReceivedHttpError', {
        'request': {...page, 'isForMainFrame': true},
        'errorResponse': {'statusCode': 500},
      });
      expect(session, null);
      expect(find.text('load failed'), findsOneWidget);
      expect(documentSession, isNull);
      await expectLater(
        old.sendToJs(key: 'stale', data: null),
        throwsStateError,
      );
      await expectLater(old.callJsFunction('example.update'), throwsStateError);
      await event('onLoadStop', page);
      expect(session, null);
      await event('onLoadStart', page);
      expect(find.text('load failed'), findsNothing);
      await event('onLoadStop', page);
      expect(session, isNotNull);
      // The current history entry can differ from the startup URL, including
      // a route changed without loading a new document.
      const currentPage = {
        'url': 'https://example.com/workspace?lang=zh#/live',
      };
      currentUrl = currentPage['url'];
      await event('onUpdateVisitedHistory', {
        ...currentPage,
        'isReload': false,
      });
      final beforeRefresh = session!;
      await tester.sendKeyDownEvent(LogicalKeyboardKey.f5);
      await tester.pump();
      expect(refreshes, 1);
      expect(loadedUrls.single, currentPage['url']);
      // No navigation event yet: beforeunload may still cancel the refresh.
      expect(identical(session, beforeRefresh), isTrue);
      expect(await session!.callJsFunction('example.update'), {'called': true});
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.f5);
      expect(refreshes, 1);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.f5);
      await event('onLoadStart', currentPage);
      expect(session, isNull);
      await expectLater(
        beforeRefresh.sendToJs(key: 'after-refresh'),
        throwsStateError,
      );
      await event('onLoadStop', currentPage);
      expect(session, isNotNull);

      const nextUrl = 'https://example.com/rooms/42?lang=en#/transcript';
      currentUrl = nextUrl;
      await event('onUpdateVisitedHistory', {
        'url': nextUrl,
        'isReload': false,
      });
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      final cancelledRefreshSession = session;
      await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      expect(refreshes, 2);
      expect(loadedUrls.last, nextUrl);
      // Simulate cancelling beforeunload: there is no onLoadStart/Stop.
      expect(identical(session, cancelledRefreshSession), isTrue);
      expect(await session!.callJsFunction('example.update'), {'called': true});

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.f5);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(refreshes, 2);

      failRefresh = true;
      await tester.sendKeyEvent(LogicalKeyboardKey.f5);
      await tester.pump();
      expect(refreshes, 3);
      expect(identical(session, cancelledRefreshSession), isTrue);
      expect(find.text('load failed'), findsNothing);
      failRefresh = false;

      await event('onReceivedHttpError', {
        'request': {...page, 'isForMainFrame': true},
        'errorResponse': {'statusCode': 500},
      });
      expect(find.text('load failed'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.f5);
      await tester.pump();
      expect(refreshes, 4);
      expect(find.text('load failed'), findsOneWidget);
      await event('onLoadStart', currentPage);
      expect(find.text('load failed'), findsNothing);
      await event('onLoadStop', currentPage);
      expect(session, isNotNull);
      expect(creations, 1);
      expect(loadedUrls, [currentPage['url'], nextUrl, nextUrl, nextUrl]);
      expect(urlReads, 4);
      // Do not fall back to the startup address when no document URL exists.
      currentUrl = null;
      await tester.sendKeyEvent(LogicalKeyboardKey.f5);
      await tester.pump();
      expect(refreshes, 4);
      expect(urlReads, 5);
      currentUrl = 'https://example.com/final';
      // A successful grant is reused for subsequent captures and same-origin
      // reloads, without reading storage or presenting a second dialog.
      expect(
        (await permission('https://example.com', [
          1,
        ], decision: true))['action'],
        1,
      );
      final readsAfterGrant = storageReads;
      expect((await permission('https://example.com', [1]))['action'], 1);
      expect(find.text('麦克风授权'), findsNothing);
      expect(storageReads, readsAfterGrant);
      // An unknown advisory status is not a revocation of the site's grant.
      systemMicrophoneStatus = null;
      expect((await permission('https://example.com', [1]))['action'], 1);
      expect(find.text('麦克风授权'), findsNothing);
      systemMicrophoneStatus = 'allowed';
      await event('onLoadStart', {'url': currentUrl});
      expect((await permission('https://example.com', [1]))['action'], 1);
      expect(find.text('麦克风授权'), findsNothing);
      expect((await permission('https://example.com:444', [1]))['action'], 0);
      expect((await permission('https://example.com', [2]))['action'], 0);
      // OS denial must revoke a remembered grant. Once restored, prompt again.
      systemMicrophoneStatus = 'deniedByUser';
      final revoked = permission('https://example.com', [1]);
      await tester.pumpAndSettle();
      expect(find.text('麦克风访问受限'), findsOneWidget);
      expect(find.text('允许'), findsNothing);
      await tester.tap(find.text('关闭'));
      await tester.pumpAndSettle();
      expect((await revoked)['action'], 0);
      expect(savedMicrophoneGrants, isNot(contains('https://example.com')));
      systemMicrophoneStatus = 'allowed';
      expect(
        (await permission('https://example.com', [
          1,
        ], decision: false))['action'],
        0,
      );
      final closedPermission = permission('https://example.com', [1]);
      await tester.pumpAndSettle();
      expect(find.text('麦克风授权'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect((await closedPermission)['action'], 0);

      Future<void> reopen() async {
        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              home: AssetWebView(registry: registry, errorText: 'load failed'),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await reopen();
      expect(
        (await permission('https://example.com', [
          1,
        ], decision: true))['action'],
        1,
      );
      expect(savedMicrophoneGrants, contains('https://example.com'));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      // A newly constructed WebView reads the host store, with no in-memory
      // permission state carried across from the destroyed view.
      await reopen();
      expect((await permission('https://example.com', [1]))['action'], 1);
      expect(find.text('麦克风授权'), findsNothing);
      expect((await permission('https://example.com:444', [1]))['action'], 0);
      failPermissionStore = true;
      expect((await permission('https://example.com', [1]))['action'], 0);
      expect(find.text('麦克风授权'), findsNothing);
      failPermissionStore = false;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      debugDefaultTargetPlatformOverride = null;
    },
  );
}
