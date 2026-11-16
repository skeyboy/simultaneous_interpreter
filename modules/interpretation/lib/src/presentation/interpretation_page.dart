import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interpreter_core/interpreter_core.dart';
import 'package:interpreter_localization/interpreter_localization.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_webview/interpreter_webview.dart';
import '../application/providers.dart';
import '../application/workspace_bridge.dart';
import '../application/interpreter_window_bridge.dart';
import '../application/language_bridge.dart';
import 'window_presentation_smoke_test.dart';
import 'workspace_toolbar_actions.dart';

class InterpretationPage extends ConsumerStatefulWidget {
  const InterpretationPage({
    super.key,
    this.registryFactory,
    this.runtimeBindings,
    this.onWebSessionChanged,
    this.onDocumentSessionChanged,
    this.showDebugChrome =
        kDebugMode && !const bool.fromEnvironment('PACKAGED_APP'),
  });
  final BridgeRegistry Function(AppInfo, DesktopWindows)? registryFactory;
  final BridgeModuleBindings? runtimeBindings;
  final ValueChanged<WebBridgeSession?>? onWebSessionChanged;
  final ValueChanged<WebBridgeSession?>? onDocumentSessionChanged;

  /// Local development tools are omitted from installed Debug packages.
  final bool showDebugChrome;
  @override
  ConsumerState<InterpretationPage> createState() => _InterpretationPageState();
}

class _InterpretationPageState extends ConsumerState<InterpretationPage> {
  late final BridgeRegistry registry;
  late final BridgeModuleBindings runtimeBindings;
  WebBridgeSession? session;
  bool runtimeRegistered = false;
  bool floating = false;
  String? nativeError;
  bool logsError = false;
  bool messageSent = false;
  final _workspaceBounds = GlobalKey();
  final _webViewBounds = GlobalKey();
  Size _normalInsets = Size.zero;
  Future<void> _resizeQueue = Future.value();

  Size? _sizeOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize ? box.size : null;
  }

  void _captureNormalInsets() {
    final outer = _sizeOf(_workspaceBounds), web = _sizeOf(_webViewBounds);
    if (!floating && outer != null && web != null) {
      _normalInsets = Size(
        (outer.width - web.width).clamp(0, outer.width).toDouble(),
        (outer.height - web.height).clamp(0, outer.height).toDouble(),
      );
    }
  }

  Future<Map<String, Object?>> _resizeWebViewport(WindowSizeOptions options) {
    final result = _resizeQueue.then((_) => _applyViewportSize(options));
    _resizeQueue = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return result;
  }

  Future<void> _settleWindowLayout() async {
    // Native metrics arrive asynchronously. Complete after a real layout frame,
    // rather than returning to JS while the old normal/floating chrome is shown.
    await Future<void>.delayed(const Duration(milliseconds: 20));
    if (!mounted) throw StateError('Window page disposed');
    WidgetsBinding.instance.scheduleFrame();
    await WidgetsBinding.instance.endOfFrame;
  }

  Future<void> _settleWebViewport(Size expected) async {
    final document = session;
    if (document == null) return;
    // Flutter layout and the asynchronous WebView2 viewport update are separate.
    // Confirm programmatic resizes before replying to JS. Live border dragging
    // does not enter this path and remains free to render at its own cadence.
    final elapsed = Stopwatch()..start();
    while (mounted && identical(session, document)) {
      final viewport = await document.readViewport();
      if (viewport == null) return;
      if (viewport is Map &&
          viewport['width'] == expected.width.round() &&
          viewport['height'] == expected.height.round()) {
        return;
      }
      if (elapsed.elapsed > const Duration(seconds: 2)) {
        throw StateError('WebView viewport did not reach the window layout');
      }
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    throw StateError('Window document changed during resize');
  }

  Future<Map<String, Object?>> _applyViewportSize(
    WindowSizeOptions options,
  ) async {
    if (!mounted) throw StateError('Window page disposed');
    _captureNormalInsets();
    final targetFloating = options.mode == null
        ? floating
        : options.mode == 'floating';
    final insets = targetFloating ? Size.zero : _normalInsets;
    final windows = ref.read(desktopWindowsProvider);
    var state = await windows.setSize(
      WindowSizeOptions(
        width: options.width == null
            ? null
            : options.width! + insets.width.round(),
        height: options.height == null
            ? null
            : options.height! + insets.height.round(),
        mode: options.mode,
        resizable: options.resizable,
        x: options.x,
        y: options.y,
      ),
    );
    if (!mounted) throw StateError('Window page disposed');
    setState(() => floating = state['mode'] == 'floating');
    await _settleWindowLayout();
    // Re-measure after the target width and chrome have been laid out: text
    // scaling, wrapping and language changes can alter the normal insets.
    for (var attempt = 0; attempt < 3; attempt++) {
      final web = _sizeOf(_webViewBounds);
      if (web == null) break;
      final dx = options.width == null
          ? 0
          : (options.width! - web.width).round();
      final dy = options.height == null
          ? 0
          : (options.height! - web.height).round();
      if (dx == 0 && dy == 0) break;
      state = await windows.setSize(
        WindowSizeOptions(
          width: dx == 0 ? null : (state['clientWidth'] as num).round() + dx,
          height: dy == 0 ? null : (state['clientHeight'] as num).round() + dy,
        ),
      );
      await _settleWindowLayout();
    }
    _captureNormalInsets();
    final web = _sizeOf(_webViewBounds);
    if (web != null &&
        ((options.width != null && (web.width - options.width!).abs() > 1) ||
            (options.height != null &&
                (web.height - options.height!).abs() > 1))) {
      throw StateError('Requested WebView viewport size was not reached');
    }
    if (web != null) await _settleWebViewport(web);
    return {
      ...state,
      if (web != null) 'viewportWidth': web.width.round(),
      if (web != null) 'viewportHeight': web.height.round(),
    };
  }

  @override
  void initState() {
    super.initState();
    final appInfo = ref.read(appInfoProvider);
    final windows = ref.read(desktopWindowsProvider);
    registry =
        widget.registryFactory?.call(appInfo, windows) ??
        createWorkspaceRegistry(appInfo: appInfo, windows: windows);
    registerInterpreterWindowHandlers(
      registry,
      windows,
      resizeWindow: _resizeWebViewport,
    );
    runtimeBindings =
        widget.runtimeBindings ??
        RuntimeBridgeModuleBindings(runtimeBridgeApi: RuntimeBridgeApi());
    runtimeRegistered = runtimeBindings.handlerNames.every(
      (name) => registry[name] != null,
    );
    registerLanguageHandler(registry);
  }

  void _sendLocale() {
    session
        ?.sendToJs(
          key: 'locale.changed',
          data: {
            'lang': LocaleSettings.currentLocale.flutterLocale.toLanguageTag(),
          },
        )
        .catchError((Object error) {
          debugPrint('Could not notify web page of locale: $error');
          return null;
        });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Translations.of(context);
    _sendLocale();
  }

  @override
  void dispose() {
    widget.onWebSessionChanged?.call(null);
    registry.dispose();
    super.dispose();
  }

  Future<void> _openLogs() async {
    try {
      await ref.read(desktopWindowsProvider).openLogs();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            Translations.of(context).workspace.logsFailed(error: '$error'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = Translations.of(context);
    final count = widget.showDebugChrome ? ref.watch(eventCountProvider) : 0;
    return Scaffold(
      key: _workspaceBounds,
      appBar: floating || !widget.showDebugChrome
          ? null
          : AppBar(
              title: Text(strings.workspaceTitle),
              actions: [
                WorkspaceToolbarActions(
                  children: [
                    IconButton(
                      tooltip: runtimeRegistered
                          ? strings.workspace.removeRuntime
                          : strings.workspace.registerRuntime,
                      icon: Icon(
                        runtimeRegistered
                            ? Icons.extension_off
                            : Icons.extension,
                      ),
                      onPressed: () {
                        if (runtimeRegistered) {
                          for (final name in runtimeBindings.handlerNames) {
                            registry.unregister(name);
                          }
                        } else {
                          runtimeBindings.registerInto(registry);
                        }
                        setState(() => runtimeRegistered = !runtimeRegistered);
                      },
                    ),
                    IconButton(
                      tooltip: strings.common.openLogs,
                      icon: const Icon(Icons.article_outlined),
                      onPressed: () async {
                        try {
                          await ref.read(desktopWindowsProvider).openLogs();
                        } catch (error) {
                          if (mounted)
                            setState(() {
                              nativeError = '$error';
                              logsError = true;
                            });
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
                                if (mounted)
                                  setState(() {
                                    nativeError = null;
                                    messageSent = true;
                                  });
                              } catch (error) {
                                if (mounted)
                                  setState(() {
                                    nativeError = '$error';
                                    logsError = false;
                                  });
                              }
                            },
                      child: Text(strings.workspace.sendMessage),
                    ),
                    TextButton(
                      onPressed: () => LocaleSettings.setLocale(
                        LocaleSettings.currentLocale == AppLocale.en
                            ? AppLocale.zhCn
                            : AppLocale.en,
                      ),
                      child: Text(strings.common.languageToggle),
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
                                if (mounted)
                                  setState(() {
                                    nativeError = '$error';
                                    logsError = false;
                                  });
                              }
                            },
                      child: Text('${strings.sendEvent} ($count)'),
                    ),
                  ],
                ),
              ],
            ),
      bottomNavigationBar: floating || !widget.showDebugChrome
          ? null
          : Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                nativeError != null
                    ? (logsError
                          ? strings.workspace.logsFailed(error: nativeError!)
                          : strings.workspace.sendFailed(error: nativeError!))
                    : messageSent
                    ? strings.workspace.messageSent
                    : strings.workspace.noJsCall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
      body: SizedBox.expand(
        key: _webViewBounds,
        child: RepaintBoundary(
          child: AssetWebView(
            onOpenLogs: _openLogs,
            onStartWindowDrag: ref.read(desktopWindowsProvider).startDragging,
            onDocumentSessionChanged: widget.onDocumentSessionChanged,
            onSessionChanged: (value) {
              widget.onWebSessionChanged?.call(value);
              final previous = session;
              if (mounted) setState(() => session = value);
              if (value != null) _sendLocale();
              if (value != null &&
                  !identical(previous, value) &&
                  const bool.fromEnvironment(
                    'WINDOW_PRESENTATION_SMOKE_TEST',
                  )) {
                runWindowPresentationSmokeTest(value);
              }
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
        ),
      ),
    );
  }
}
