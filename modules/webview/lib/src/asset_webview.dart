import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'desktop_web_runtime.dart';

import 'web_bridge_session.dart';

class AssetWebView extends StatefulWidget {
  const AssetWebView({
    super.key,
    this.registry,
    this.dispatcher,
    required this.errorText,
    this.onSessionChanged,
  }) : assert(
         (registry == null) != (dispatcher == null),
         'Provide either registry or legacy dispatcher',
       );
  final BridgeRegistry? registry;
  final BridgeDispatcher? dispatcher;
  final ValueChanged<WebBridgeSession?>? onSessionChanged;
  final String errorText;
  @override
  State<AssetWebView> createState() => _AssetWebViewState();
}

class _AssetWebViewState extends State<AssetWebView> {
  bool failed = false;
  bool get ready => sessions.ready;
  int notification = 0;
  late BridgeRegistry registry;
  bool ownsRegistry = false;
  StreamSubscription<BridgeRegistration>? subscription;
  InAppWebViewController? controller;
  final attached = <String>{};
  late final sessions = WebBridgeSessions(
    sendRequest: sendRequest,
    sendEvent: sendEvent,
  );
  static void validateName(String name) {
    const reserved = {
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
    bindRegistry();
  }

  void bindRegistry() {
    ownsRegistry = widget.registry == null;
    registry =
        widget.registry ??
        (BridgeRegistry()
          ..register(BridgeRegistry.defaultHandlerName, widget.dispatcher!));
    registry.addNameValidator(validateName);
    subscription = registry.changes.listen((change) {
      if (change.added) {
        attach(change.name);
        if (ready) sessions.add(change.name);
      } else {
        controller?.removeJavaScriptHandler(handlerName: change.name);
        attached.remove(change.name);
        sessions.remove(change.name);
      }
      if (ready) notify();
    });
  }

  void notify() {
    final ticket = ++notification;
    // Coalesce changes so queued notifications never publish stale snapshots.
    scheduleMicrotask(() {
      if (mounted && ticket == notification) {
        widget.onSessionChanged?.call(sessions.snapshot);
      }
    });
  }

  void reset({bool publish = true}) {
    sessions.invalidate();
    if (publish) notify();
  }

  void attach(String name) {
    final target = controller;
    if (target == null) return;
    target.addJavaScriptHandler(
      handlerName: name,
      callback: (args) {
        final input = args.length == 1 ? args.first : null;
        if (input is Map && input['type'] == 'response') {
          if (input['handlerName'] != null && input['handlerName'] != name)
            return registry.dispatch(name, input);
          try {
            sessions.receive(name, input);
          } on FormatException {
            return registry.dispatch(name, input);
          }
          return null;
        }
        return registry.dispatch(name, input);
      },
    );
    attached.add(name);
  }

  Future<void> sendRequest(String name, Map<String, Object?> message) async {
    final encoded = jsonEncode({...message, 'handlerName': name});
    final routed =
        'window.interpreterBridge.receive(${jsonEncode(name)}, $encoded)';
    await controller!.evaluateJavascript(
      source: name == BridgeRegistry.defaultHandlerName
          ? 'window.interpreterBridge?.receive ? $routed : window.interpreter.receive($encoded);'
          : '$routed;',
    );
  }

  Future<void> sendEvent(String name, String event, Object? payload) async {
    await controller!.evaluateJavascript(
      source:
          'window.dispatchEvent(new CustomEvent("interpreter:event", {detail:${jsonEncode({'version': 1, 'handlerName': name, 'event': event, 'payload': payload})}}));',
    );
  }

  @override
  void didUpdateWidget(covariant AssetWebView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.registry, widget.registry) ||
        !identical(oldWidget.dispatcher, widget.dispatcher)) {
      final wasReady = ready;
      subscription?.cancel();
      registry.removeNameValidator(validateName);
      for (final name in attached) {
        controller?.removeJavaScriptHandler(handlerName: name);
      }
      attached.clear();
      reset();
      if (ownsRegistry) registry.dispose();
      bindRegistry();
      for (final name in registry.names) {
        attach(name);
      }
      if (wasReady) {
        sessions.open(registry.names);
        notify();
      }
    }
  }

  @override
  void dispose() {
    subscription?.cancel();
    registry.removeNameValidator(validateName);
    sessions.dispose();
    for (final name in attached) {
      controller?.removeJavaScriptHandler(handlerName: name);
    }
    if (ownsRegistry) registry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      InAppWebView(
        webViewEnvironment: DesktopWebRuntime.environment,
        initialFile: DesktopWebRuntime.contentUri == null
            ? 'assets/web/index.html'
            : null,
        initialUrlRequest: DesktopWebRuntime.contentUri == null
            ? null
            : URLRequest(url: WebUri(DesktopWebRuntime.contentUri.toString())),
        initialSettings: InAppWebViewSettings(
          javaScriptEnabled: true,
          useShouldOverrideUrlLoading: true,
        ),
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
        onWebViewCreated: (value) {
          controller = value;
          for (final name in registry.names) {
            attach(name);
          }
        },
        onLoadStart: (controller, url) {
          reset();
          if (mounted && failed) setState(() => failed = false);
        },
        onLoadStop: (controller, url) {
          if (failed || ready) return;
          sessions.open(registry.names);
          notify();
        },
        onReceivedError: (controller, request, error) {
          if (request.isForMainFrame == true && mounted) {
            reset();
            setState(() => failed = true);
          }
        },
        onReceivedHttpError: (controller, request, response) {
          if (request.isForMainFrame == true && mounted) {
            reset();
            setState(() => failed = true);
          }
        },
      ),
      if (failed)
        Positioned.fill(
          child: ColoredBox(
            color: Colors.white,
            child: Center(child: Text(widget.errorText)),
          ),
        ),
    ],
  );
}
