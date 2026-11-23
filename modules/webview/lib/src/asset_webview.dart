import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_app_update/interpreter_app_update.dart';
import 'package:interpreter_logging/logging.dart';
import 'package:interpreter_localization/interpreter_localization.dart';
import 'desktop_web_runtime.dart';
import 'window_drag_script.dart';
import 'web_background_script.dart';
import 'web_context_menu.dart';
import 'web_navigation_history.dart';
import 'windows_microphone_access.dart';
import 'microphone_permission_store.dart';
import 'microphone_permission_dialog.dart';

import 'web_bridge_session.dart';
import 'window_page_actions.dart';

class AssetWebView extends StatefulWidget {
  const AssetWebView({
    super.key,
    required this.registry,
    required this.errorText,
    this.onSessionChanged,
    this.onDocumentSessionChanged,
    this.onStartWindowDrag,
    this.onOpenLogs,
  });
  static const windowDragMetadata = #interpreterWebViewWindowDrag;
  final Future<void> Function()? onStartWindowDrag;
  final Future<void> Function()? onOpenLogs;
  final BridgeRegistry registry;
  final ValueChanged<WebBridgeSession?>? onSessionChanged;

  /// Available from navigation start, before page-mounted bridge requests.
  final ValueChanged<WebBridgeSession?>? onDocumentSessionChanged;
  final String errorText;
  @override
  State<AssetWebView> createState() => _AssetWebViewState();
}

class _AssetWebViewState extends State<AssetWebView> {
  late final WindowPageActions windowActions;
  // Diagnostic A/B build: keep page/bridge JS, disable host interaction hooks.
  static const disableInteractionScripts =
      kDebugMode && bool.fromEnvironment('DISABLE_WEBVIEW_INTERACTION_SCRIPTS');
  final contextMenuKey = GlobalKey<WebContextMenuState>();
  bool failed = false;
  Color? webBackground;
  static InAppWebViewSettings createWebViewSettings({
    bool transparent = false,
  }) => InAppWebViewSettings(
    transparentBackground: transparent,
    disableContextMenu: true,
    javaScriptEnabled: true,
    useShouldOverrideUrlLoading: true,
  );
  bool get ready => session != null;
  int notification = 0;
  late BridgeRegistry registry;
  StreamSubscription<BridgeRegistration>? subscription;
  InAppWebViewController? controller;
  final attached = <String>{};
  WebBridgeSession? session;
  WebBridgeSession? documentSession;
  int documentGeneration = 0;
  final historyChanges = ValueNotifier(0);
  int languageReadSequence = 0;
  Completer<bool>? permissionDecision;
  DialogRoute<bool>? permissionDialog;
  String? permissionOrigin;
  int? permissionGeneration;
  Timer? permissionTimer;

  Future<void> syncWebLanguage(
    InAppWebViewController target,
    int generation,
  ) async {
    final sequence = ++languageReadSequence;
    final previousLocale = LocaleSettings.currentLocale;
    bool current() =>
        mounted &&
        !failed &&
        generation == documentGeneration &&
        sequence == languageReadSequence &&
        controller?.getViewId() == target.getViewId() &&
        LocaleSettings.currentLocale == previousLocale;
    try {
      final settings = await target
          .evaluateJavascript(
            source: "window.localStorage.getItem('recordinginitData');",
          )
          .timeout(const Duration(seconds: 2));
      if (!current()) return;
      final language = webSettingsLanguage(settings);
      if (language == null) return;
      final followDevice = language.toLowerCase() == 'system';
      final locale = followDevice
          ? AppLocaleUtils.findDeviceLocale()
          : resolveAppLanguage(language);
      if (locale == null) return;
      // Load deferred resources before the final freshness check. A navigation
      // or an explicit changeLang during loading must win over this read.
      await locale.build();
      if (!current()) return;
      LocaleSettings.setLocaleSync(locale, listenToDeviceLocale: followDevice);
    } catch (error) {
      // Storage may be absent, malformed or inaccessible. Keep the host locale.
      debugPrint('Could not read Web language settings: $error');
    }
  }

  void finishPermission(bool allowed) {
    final pending = permissionDecision;
    if (pending == null) return;
    permissionDecision = null;
    permissionOrigin = null;
    permissionGeneration = null;
    permissionTimer?.cancel();
    permissionTimer = null;
    pending.complete(allowed);
    final route = permissionDialog;
    permissionDialog = null;
    if (route != null) {
      scheduleMicrotask(() {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
    }
  }

  Future<bool> askMicrophone(Uri origin, int generation, String status) {
    if (permissionDecision != null) {
      return permissionOrigin == origin.origin &&
              permissionGeneration == generation
          ? permissionDecision!.future
          : Future.value(false);
    }
    final pending = Completer<bool>();
    permissionDecision = pending;
    permissionOrigin = origin.origin;
    permissionGeneration = generation;
    final blocked = status == 'deniedByUser' || status == 'deniedBySystem';
    final route = DialogRoute<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () =>
                finishPermission(false),
          },
          child: MicrophonePermissionDialog(
            origin: origin.origin,
            blocked: blocked,
            unknownStatus: status != 'allowed',
            onDeny: () => finishPermission(false),
            onAllow: () => finishPermission(true),
            onSettings: () async {
              finishPermission(false);
              try {
                await WindowsMicrophoneAccess.openSettings();
              } on Exception catch (error) {
                debugPrint('Open microphone settings failed: $error');
              }
            },
          ),
        );
      },
    );
    permissionDialog = route;
    permissionTimer = Timer(
      const Duration(seconds: 60),
      () => finishPermission(false),
    );
    Navigator.of(context, rootNavigator: true).push(route).then((_) {
      if (identical(permissionDecision, pending)) finishPermission(false);
    });
    return pending.future;
  }

  static bool sameWebOrigin(Uri a, Uri b) =>
      a.scheme == b.scheme && a.host == b.host && a.port == b.port;

  Future<PermissionResponse> requestPermission(
    InAppWebViewController target,
    PermissionRequest request,
  ) async {
    var allowed = false;
    final generation = documentGeneration;
    try {
      final origin = Uri.tryParse(request.origin.toString());
      final configured = DesktopWebRuntime.contentUri;
      final microphoneOnly =
          request.resources.length == 1 &&
          request.resources.every(
            (r) => r.toValue() == PermissionResourceType.MICROPHONE.toValue(),
          );
      final secure =
          origin != null &&
          (origin.scheme == 'https' ||
              (origin.scheme == 'http' &&
                  const [
                    'localhost',
                    '127.0.0.1',
                    '::1',
                  ].contains(origin.host)));
      if (Platform.isWindows &&
          mounted &&
          microphoneOnly &&
          secure &&
          configured != null &&
          sameWebOrigin(origin, configured)) {
        final current = await target.getUrl();
        allowed =
            mounted &&
            !failed &&
            controller?.getViewId() == target.getViewId() &&
            generation == documentGeneration &&
            current != null &&
            sameWebOrigin(origin, Uri.parse(current.toString()));
        if (allowed) {
          final status = await WindowsMicrophoneAccess.status();
          allowed = mounted && generation == documentGeneration && !failed;
          final blocked =
              status == 'deniedByUser' || status == 'deniedBySystem';
          if (blocked) await MicrophonePermissionStore.revoke(origin.origin);
          final remembered =
              !blocked &&
              await MicrophonePermissionStore.contains(origin.origin);
          allowed =
              allowed && mounted && generation == documentGeneration && !failed;
          if (allowed && !remembered) {
            // Only read language settings when an actual prompt is needed.
            await syncWebLanguage(target, generation);
            allowed = mounted && generation == documentGeneration && !failed;
            if (allowed)
              allowed = await askMicrophone(origin, generation, status);
          }
          if (allowed &&
              mounted &&
              generation == documentGeneration &&
              !failed) {
            final latest = await target.getUrl();
            allowed =
                mounted &&
                generation == documentGeneration &&
                !failed &&
                controller?.getViewId() == target.getViewId() &&
                latest != null &&
                sameWebOrigin(origin, Uri.parse(latest.toString()));
            if (allowed && !remembered) {
              await MicrophonePermissionStore.remember(origin.origin);
              allowed = mounted && generation == documentGeneration && !failed;
            }
          } else {
            allowed = false;
          }
        }
      }
    } catch (error) {
      allowed = false;
      debugPrint('WebView microphone permission failed: $error');
    }
    if (allowed) DesktopWebRuntime.updateMediaDocuments.add(this);
    return PermissionResponse(
      resources: request.resources,
      action: allowed
          ? PermissionResponseAction.GRANT
          : PermissionResponseAction.DENY,
    );
  }

  static void validateName(String name) {
    const reserved = {
      webContextMenuHandlerName,
      'onLoadResource',
      'shouldInterceptAjaxRequest',
      'onAjaxReadyStateChange',
      'onAjaxProgress',
      'shouldInterceptFetchRequest',
      'onPrintRequest',
      'onWindowFocus',
      'onWindowBlur',
      'callAsyncJavaScript',
      'evaluateJavaScriptWithContentWorld',
    };
    if (reserved.contains(name))
      throw ArgumentError.value(
        name,
        'handlerName',
        'Reserved by WebView transport',
      );
  }

  @override
  void initState() {
    super.initState();
    windowActions = WindowPageActions(refreshCurrentPage)..attach();
    bindRegistry();
  }

  void bindRegistry() {
    registry = widget.registry;
    registry.addNameValidator(validateName);
    subscription = registry.changes.listen((change) {
      if (change.added) {
        attach(change.name);
      } else {
        controller?.removeJavaScriptHandler(handlerName: change.name);
        attached.remove(change.name);
      }
      if (ready) notify();
    });
  }

  void notify() {
    final ticket = ++notification;
    // Coalesce changes so queued notifications never publish stale snapshots.
    scheduleMicrotask(() {
      if (mounted && ticket == notification) {
        widget.onSessionChanged?.call(session);
      }
    });
  }

  void reset({bool publish = true}) {
    DesktopWebRuntime.updateMediaDocuments.remove(this);
    documentSession?.invalidate();
    documentSession = null;
    widget.onDocumentSessionChanged?.call(null);
    session?.invalidate();
    session = null;
    if (publish) notify();
  }

  void attach(String name) {
    final target = controller;
    if (target == null) return;
    target.addJavaScriptHandler(
      handlerName: name,
      callback: (args) async {
        if (name == 'shortcutBridge' ||
            name == 'interpreterSetShortcuts' ||
            name == 'appUpdate' ||
            name == 'getFlutterVersion') {
          final generation = documentGeneration;
          final configured = DesktopWebRuntime.contentUri;
          final current = await target.getUrl();
          if (!mounted ||
              failed ||
              generation != documentGeneration ||
              configured == null ||
              current == null ||
              !sameWebOrigin(configured, Uri.parse(current.toString()))) {
            if (name == 'appUpdate' || name == 'getFlutterVersion') {
              throw StateError(
                'UNTRUSTED_SOURCE: Update document is no longer authorized',
              );
            }
            if (name == 'interpreterSetShortcuts') {
              return {
                'success': false,
                'errors': [
                  {'reason': 'forbidden'},
                ],
              };
            }
            return {
              'ok': false,
              'error': {'code': 'FORBIDDEN', 'message': t.shortcuts.forbidden},
            };
          }
        }
        return registry.dispatchJavaScriptHandler(name, args);
      },
    );
    attached.add(name);
  }

  Future<dynamic> sendToJs({
    required String key,
    dynamic data = const {},
  }) async {
    final jsonStr = jsonEncode({'key': key, 'data': data});
    if (kDebugMode) debugPrint('sendToJs receiveFlutter ==> $jsonStr');
    return controller!.evaluateJavascript(
      source:
          "window.dispatchEvent(new CustomEvent('receiveFlutter', { detail: $jsonStr }));",
    );
  }

  Future<dynamic> callJsFunction(String name, List<Object?> arguments) async {
    final result = await controller!.callAsyncJavaScript(
      functionBody: '''
        let receiver = window;
        for (const part of path.slice(0, -1)) receiver = receiver?.[part];
        const target = receiver?.[path[path.length - 1]];
        if (typeof target !== 'function') {
          throw new Error('JavaScript function unavailable: ' + path.join('.'));
        }
        return await target.apply(receiver, args);
      ''',
      arguments: {'path': name.split('.'), 'args': arguments},
    );
    if (result == null)
      throw StateError('JavaScript function returned no reply');
    if (result.error != null) throw StateError('${result.error}');
    return result.value;
  }

  WebBridgeSession createSession() => WebBridgeSession(
    sendToJs,
    callFunction: callJsFunction,
    readViewport: () async {
      final result = await controller!.callAsyncJavaScript(
        functionBody: 'return {width: innerWidth, height: innerHeight};',
      );
      if (result == null || result.error != null) {
        throw StateError('Could not read WebView viewport: ${result?.error}');
      }
      return result.value;
    },
  );

  Future<void> refreshCurrentPage() async {
    final target = controller;
    if (target == null) return;
    try {
      // Read from this browser instance, never from the startup configuration.
      // This includes routes changed via pushState/replaceState or a hash.
      final currentUrl = await target.getUrl();
      if (!mounted || !identical(controller, target) || currentUrl == null) {
        return;
      }
      if (currentUrl.toString().isEmpty ||
          currentUrl.toString() == 'about:blank') {
        return;
      }
      // Keep the live session until navigation actually begins: the browser
      // can reject/cancel this request without replacing the current document.
      // Navigate(currentUrl) can be a same-document navigation when the URL
      // contains a hash. Reload must recreate the current document instead.
      await target.reload();
    } catch (error) {
      // A failed refresh command does not mean the current document failed.
      debugPrint('WebView refresh failed: $error');
    }
  }

  Future<bool> canNavigateBack() async {
    final target = controller;
    final revision = historyChanges.value;
    if (target == null || !mounted) return false;
    try {
      if (!await target.canGoBack()) return false;
      final history = await target.getCopyBackForwardList().timeout(
        const Duration(seconds: 2),
      );
      if (!mounted ||
          !identical(target, controller) ||
          historyChanges.value != revision)
        return false;
      return canReturnToPreviousPage(
        nativeCanGoBack: true,
        entries:
            history?.list
                ?.map(
                  (item) => item.url == null
                      ? null
                      : Uri.tryParse(item.url.toString()),
                )
                .toList() ??
            [],
        currentIndex: history?.currentIndex,
        allowedOrigin: DesktopWebRuntime.contentUri,
      );
    } catch (_) {
      return false;
    }
  }

  KeyEventResult onKeyEvent(FocusNode node, KeyEvent event) {
    // Native WebView focus uses WebView2's browser accelerators. This path
    // covers Flutter focus, including the load-error overlay.
    final keyboard = HardwareKeyboard.instance;
    final refresh =
        !keyboard.isAltPressed &&
        !keyboard.isMetaPressed &&
        !keyboard.isShiftPressed &&
        ((event.logicalKey == LogicalKeyboardKey.f5 &&
                !keyboard.isControlPressed) ||
            (event.logicalKey == LogicalKeyboardKey.keyR &&
                keyboard.isControlPressed));
    if (!refresh || controller == null || event is KeyUpEvent) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) unawaited(refreshCurrentPage());
    return KeyEventResult.handled;
  }

  @override
  void didUpdateWidget(covariant AssetWebView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.registry, widget.registry)) {
      final wasReady = ready;
      subscription?.cancel();
      registry.removeNameValidator(validateName);
      for (final name in attached) {
        controller?.removeJavaScriptHandler(handlerName: name);
      }
      attached.clear();
      reset();
      bindRegistry();
      for (final name in registry.names) {
        attach(name);
      }
      if (wasReady) {
        documentSession = createSession();
        widget.onDocumentSessionChanged?.call(documentSession);
        session = createSession();
        notify();
      }
    }
  }

  @override
  void dispose() {
    windowActions.dispose();
    historyChanges.dispose();
    documentGeneration++;
    finishPermission(false);
    subscription?.cancel();
    registry.removeNameValidator(validateName);
    reset(publish: false);
    controller?.removeJavaScriptHandler(handlerName: windowDragHandlerName);
    controller?.removeJavaScriptHandler(handlerName: webContextMenuHandlerName);
    for (final name in attached) {
      controller?.removeJavaScriptHandler(handlerName: name);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
    autofocus: true,
    onKeyEvent: onKeyEvent,
    child: WebContextMenu(
      key: contextMenuKey,
      enabled: kDebugMode && !disableInteractionScripts,
      historyChanges: historyChanges,
      canGoBack: canNavigateBack,
      onRefresh: refreshCurrentPage,
      onOpenLogs: widget.onOpenLogs,
      onBack: () async {
        final target = controller;
        if (target != null &&
            await canNavigateBack() &&
            mounted &&
            identical(target, controller)) {
          await target.goBack();
        }
      },
      child: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(
              color: webBackground ?? Theme.of(context).scaffoldBackgroundColor,
            ),
          ),
          MetaData(
            metaData: AssetWebView.windowDragMetadata,
            behavior: HitTestBehavior.opaque,
            child: InAppWebView(
              initialUserScripts: UnmodifiableListView([
                UserScript(
                  source: appUpdateWebClientScript,
                  injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
                  forMainFrameOnly: true,
                ),
                if (Platform.isWindows)
                  UserScript(
                    source: webBackgroundScript,
                    injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
                    forMainFrameOnly: true,
                  ),
                if (!disableInteractionScripts)
                  UserScript(
                    source: suppressPageContextMenuScript,
                    injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
                    forMainFrameOnly: true,
                  ),
                if (Platform.isWindows)
                  UserScript(
                    groupName: 'windows-flutter-env',
                    source:
                        '''
                    window.__IS_WINDOWS_FLUTTER__ = true;
                    window.IS_WINDOWS_FLUTTER = true;
                    window.__INTERPRETER_DEBUG__ = $kDebugMode;
                  ''',
                    injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
                    forMainFrameOnly: true,
                  ),
                if (!disableInteractionScripts &&
                    widget.onStartWindowDrag != null)
                  UserScript(
                    source: windowDragScript,
                    injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
                    forMainFrameOnly: true,
                  ),
              ]),
              webViewEnvironment: DesktopWebRuntime.environment,
              initialFile: DesktopWebRuntime.contentUri == null
                  ? 'assets/web/index.html'
                  : null,
              // Windows starts native initial requests before Dart has registered
              // its controller callbacks. Navigate after onWebViewCreated instead.
              initialUrlRequest:
                  Platform.isWindows || DesktopWebRuntime.contentUri == null
                  ? null
                  : URLRequest(
                      url: WebUri(DesktopWebRuntime.contentUri.toString()),
                    ),
              // The pinned Windows plugin inverts transparency at creation.
              // Apply true through setSettings before navigation instead.
              initialSettings: createWebViewSettings(),
              onConsoleMessage: (controller, message) {
                final level = message.messageLevel;
                AppLogger.instance.write(
                  level == ConsoleMessageLevel.ERROR
                      ? 'error'
                      : level == ConsoleMessageLevel.WARNING
                      ? 'warning'
                      : level == ConsoleMessageLevel.DEBUG
                      ? 'debug'
                      : 'info',
                  message.message,
                  source: 'webview.console',
                  data: {
                    'webViewId': controller.getViewId(),
                    'consoleLevel': level.toNativeValue(),
                  },
                );
              },
              onPermissionRequest: requestPermission,
              onPermissionRequestCanceled: (_, request) =>
                  finishPermission(false),
              shouldOverrideUrlLoading: (controller, action) async {
                final url = action.request.url;
                final origin = DesktopWebRuntime.contentUri;
                final allowed =
                    url != null &&
                    (origin == null
                        ? url.scheme == 'file'
                        : url.scheme == origin.scheme &&
                              url.host == origin.host &&
                              url.port == origin.port);
                return allowed
                    ? NavigationActionPolicy.ALLOW
                    : NavigationActionPolicy.CANCEL;
              },
              onWebViewCreated: (value) async {
                controller = value;
                unawaited(windowActions.setEnabled(true));
                // Register in every build mode, before the first navigation.
                // Native WebView input may bypass the parent Flutter Listener.
                value.addJavaScriptHandler(
                  handlerName: webContextMenuHandlerName,
                  callback: (arguments) async {
                    if (!kDebugMode ||
                        !mounted ||
                        arguments.length != 1 ||
                        arguments.single is! Map)
                      return null;
                    final coordinates = arguments.single as Map;
                    final x = coordinates['x'];
                    final y = coordinates['y'];
                    if (x is! num || y is! num || !x.isFinite || !y.isFinite)
                      return null;
                    final generation = documentGeneration;
                    final current = await value.getUrl();
                    final configured = DesktopWebRuntime.contentUri;
                    if (!mounted ||
                        generation != documentGeneration ||
                        !identical(controller, value) ||
                        current == null ||
                        configured == null ||
                        !sameWebOrigin(
                          configured,
                          Uri.parse(current.toString()),
                        ))
                      return null;
                    final menu = contextMenuKey.currentState;
                    final box = menu?.context.findRenderObject();
                    if (menu == null ||
                        box is! RenderBox ||
                        !box.hasSize ||
                        x < 0 ||
                        y < 0 ||
                        x > box.size.width ||
                        y > box.size.height)
                      return null;
                    unawaited(
                      menu.showAt(
                        box.localToGlobal(Offset(x.toDouble(), y.toDouble())),
                      ),
                    );
                    return null;
                  },
                );
                if (Platform.isWindows) {
                  value.addJavaScriptHandler(
                    handlerName: webBackgroundHandlerName,
                    callback: (arguments) {
                      if (!mounted || arguments.length != 1) return null;
                      final rgb = arguments.single;
                      if (rgb is! int || rgb < 0 || rgb > 0xffffff) return null;
                      final color = Color(0xff000000 | rgb);
                      if (webBackground != color) {
                        setState(() => webBackground = color);
                      }
                      return null;
                    },
                  );
                }
                if (widget.onStartWindowDrag != null) {
                  value.addJavaScriptHandler(
                    handlerName: windowDragHandlerName,
                    callback: (arguments) async {
                      if (!mounted || arguments.isNotEmpty) return null;
                      await widget.onStartWindowDrag?.call();
                      return null;
                    },
                  );
                }
                for (final name in registry.names) {
                  attach(name);
                }
                if (Platform.isWindows &&
                    DesktopWebRuntime.contentUri != null) {
                  try {
                    await value.setSettings(
                      settings: createWebViewSettings(transparent: true),
                    );
                    await value.loadUrl(
                      urlRequest: URLRequest(
                        url: WebUri(DesktopWebRuntime.contentUri.toString()),
                      ),
                    );
                  } catch (error) {
                    debugPrint('WebView startup navigation failed: $error');
                    if (mounted) setState(() => failed = true);
                  }
                }
              },
              onLoadStart: (controller, url) {
                historyChanges.value++;
                documentGeneration++;
                finishPermission(false);
                reset();
                documentSession = createSession();
                widget.onDocumentSessionChanged?.call(documentSession);
                if (mounted && failed) setState(() => failed = false);
              },
              onLoadStop: (controller, url) async {
                historyChanges.value++;
                if (failed || ready) return;
                final generation = documentGeneration;
                await syncWebLanguage(controller, generation);
                if (!mounted ||
                    failed ||
                    ready ||
                    generation != documentGeneration) {
                  return;
                }
                session = createSession();
                notify();
                if (kDebugMode &&
                    const bool.fromEnvironment('WEB_CONTEXT_MENU_SMOKE_TEST')) {
                  await controller.evaluateJavascript(
                    source:
                        "window.dispatchEvent(new MouseEvent('contextmenu', {clientX:100,clientY:100,bubbles:true,cancelable:true}));",
                  );
                }
              },
              onReceivedError: (controller, request, error) {
                if (request.isForMainFrame == true && mounted) {
                  debugPrint(
                    'WebView main document failed: ${error.type} ${error.description}',
                  );
                  finishPermission(false);
                  reset();
                  setState(() => failed = true);
                }
              },
              onUpdateVisitedHistory: (controller, url, isReload) {
                if (mounted && identical(this.controller, controller))
                  historyChanges.value++;
              },
              onReceivedHttpError: (controller, request, response) {
                if (request.isForMainFrame == true && mounted) {
                  debugPrint(
                    'WebView main document HTTP failure: ${response.statusCode}',
                  );
                  finishPermission(false);
                  reset();
                  setState(() => failed = true);
                }
              },
            ),
          ),
          if (failed)
            Positioned.fill(
              child: ColoredBox(
                color:
                    webBackground ?? Theme.of(context).scaffoldBackgroundColor,
                child: Center(child: Text(widget.errorText)),
              ),
            ),
        ],
      ),
    ),
  );
}
