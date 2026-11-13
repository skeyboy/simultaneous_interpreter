import 'dart:async';
import 'dart:convert';

import 'package:interpreter_webview/interpreter_webview.dart';

import '../domain/web_shortcut_configuration.dart';

abstract interface class WebShortcutBackend {
  /// Replaces this owner's entire transient set. Failure must leave no bindings.
  Future<Map<String, Object?>> replace(
    int generation,
    List<WebShortcutBinding> bindings,
  );
}

/// Web-sourced configuration, scoped to one document; no native persistence or
/// business action allowlist. The legacy persistent shortcut API stays separate.
class WebShortcutCoordinator {
  WebShortcutCoordinator(this.backend);
  final WebShortcutBackend backend;
  WebBridgeSession? _session;
  Future<void> _queue = Future.value();
  int _generation = 0;
  bool _closed = false, _enabled = false;
  String? _fingerprint;
  Set<String> _actions = {};

  Future<T> _serial<T>(Future<T> Function() work) {
    final next = _queue.then((_) => work());
    _queue = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  void setSession(WebBridgeSession? session) {
    if (_closed || identical(session, _session)) return;
    _session = session;
    final generation = ++_generation;
    _enabled = false;
    _fingerprint = null;
    _actions = {};
    // Synchronous revocation above prevents queued native events being delivered
    // while the platform call to release the hook is in flight.
    unawaited(
      _serial(() async {
        await backend.replace(generation, const []);
      }).catchError((Object _) {}),
    );
  }

  Future<Map<String, Object?>> apply(Object? input) {
    WebShortcutConfiguration? configuration;
    WebShortcutFault? fault;
    try {
      configuration = WebShortcutConfiguration.parse(input);
    } on WebShortcutFault catch (error) {
      fault = error;
    }
    final fingerprint = configuration == null
        ? null
        : jsonEncode([
            configuration.enabled,
            configuration.bindings
                .map((binding) => binding.toNative())
                .toList(),
          ]);
    if (!_closed &&
        _session != null &&
        fingerprint != null &&
        fingerprint == _fingerprint) {
      return Future.value({'success': true});
    }
    final generation = ++_generation;
    final session = _session;
    _enabled = false;
    _fingerprint = null;
    _actions = {};
    return _serial(() async {
      try {
        // A stale request still passes through the queue but can only release.
        if (_closed ||
            session == null ||
            !identical(session, _session) ||
            generation != _generation) {
          await backend.replace(generation, const []);
          return const WebShortcutFault('stale_document').result;
        }
        if (fault != null) {
          await backend.replace(generation, const []);
          return fault!.result;
        }
        final config = configuration!;
        final result = await backend.replace(
          generation,
          config.enabled ? config.bindings : const [],
        );
        if (generation != _generation ||
            !identical(session, _session) ||
            _closed) {
          return const WebShortcutFault('stale_document').result;
        }
        if (result['success'] == true) {
          _fingerprint = fingerprint;
          _actions = config.bindings.map((binding) => binding.action).toSet();
          _enabled = config.enabled;
        }
        return result;
      } catch (_) {
        // Never retain a partially applied configuration after a platform fault.
        try {
          await backend.replace(generation, const []);
        } catch (_) {}
        return const WebShortcutFault('backend_unavailable').result;
      }
    });
  }

  Future<void> fired(Object? input) async {
    if (input is! Map ||
        !_enabled ||
        _closed ||
        input['generation'] != _generation ||
        !_actions.contains(input['action']))
      return;
    final session = _session;
    if (session == null) return;
    try {
      await session.sendToJs(
        key: 'interpreterShortcut',
        data: {'action': input['action']},
      );
    } catch (_) {
      /* Invalidated documents never replay actions. */
    }
  }

  Future<void> close() {
    _closed = true;
    _enabled = false;
    _session = null;
    _actions = {};
    final generation = ++_generation;
    return _serial(() async {
      await backend.replace(generation, const []);
    });
  }
}
