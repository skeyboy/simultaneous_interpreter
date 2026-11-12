import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'desktop_web_runtime.dart';

import 'web_bridge_session.dart';

class AssetWebView extends StatefulWidget {
  const AssetWebView({
    super.key,
    required this.registry,
    required this.errorText,
    this.onSessionChanged,
  });
  final BridgeRegistry registry;
  final ValueChanged<WebBridgeSession?>? onSessionChanged;
  final String errorText;
  @override
  State<AssetWebView> createState() => _AssetWebViewState();
}

class _AssetWebViewState extends State<AssetWebView> {
  bool failed = false;
  bool get ready => session != null;
  int notification = 0;
  late BridgeRegistry registry;
  StreamSubscription<BridgeRegistration>? subscription;
  InAppWebViewController? controller;
  final attached = <String>{};
  WebBridgeSession? session;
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
    session?.invalidate();
    session = null;
    if (publish) notify();
  }

  void attach(String name) {
    final target = controller;
    if (target == null) return;
    target.addJavaScriptHandler(
      handlerName: name,
      callback: (args) {
        return registry.dispatch(name, args.length == 1 ? args.first : null);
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
        session = WebBridgeSession(sendToJs);
        notify();
      }
    }
  }

  @override
  void dispose() {
    subscription?.cancel();
    registry.removeNameValidator(validateName);
    reset(publish: false);
    for (final name in attached) {
      controller?.removeJavaScriptHandler(handlerName: name);
    }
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
        initialUrlRequest: Platform.isWindows || DesktopWebRuntime.contentUri == null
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
        onWebViewCreated: (value) async {
          controller = value;
          for (final name in registry.names) {
            attach(name);
          }
          if (Platform.isWindows && DesktopWebRuntime.contentUri != null) {
            try {
              await value.loadUrl(urlRequest: URLRequest(
                url: WebUri(DesktopWebRuntime.contentUri.toString()),
              ));
            } catch (error) {
              debugPrint('WebView startup navigation failed: $error');
              if (mounted) setState(() => failed = true);
            }
          }
        },
        onLoadStart: (controller, url) {
          reset();
          if (mounted && failed) setState(() => failed = false);
        },
        onLoadStop: (controller, url) {
          if (failed || ready) return;
          session = WebBridgeSession(sendToJs);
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
