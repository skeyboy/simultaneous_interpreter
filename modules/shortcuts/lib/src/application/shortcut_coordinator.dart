import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../domain/shortcut_binding.dart';

import 'package:interpreter_logging/logging.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_webview/interpreter_webview.dart';

abstract interface class ShortcutBackend {
  Future<void> reset();
  Future<Object> register(
    Map<String, Object?> binding,
    void Function() pressed,
  );
  Future<void> unregister(Object handle);
}

abstract interface class ShortcutStore {
  Future<Map<String, Object?>?> read();
  Future<void> write(Map<String, Object?> value);
  Future<void> close();
}

/// Application-owned coordinator. Only the main engine registers system keys.
class ShortcutCoordinator {
  ShortcutCoordinator(this.backend, this.store, {Set<String>? allowedActions})
    : allowedActions = allowedActions ?? actionIds;
  final Set<String> allowedActions;

  final ShortcutBackend backend;
  final ShortcutStore store;
  final _bindings = <String, Map<String, Object?>>{};
  final _handles = <String, Object>{};
  final _retiredHandles = <Object>{};
  final _errors = <String, String>{};
  final _operations = <String, (String, Map<String, Object?>)>{};
  final _pending = <String, (String, int, Timer)>{};
  final _lastPress = <String, int>{};
  final _clock = Stopwatch()..start();
  final _history = <Map<String, Object?>>[];
  final _prefix = Random.secure().nextInt(1 << 32).toRadixString(16);
  Future<void> _queue = Future.value();
  WebBridgeSession? _session;
  Set<String> _actions = {};
  bool _active = false, _started = false, _closed = false;
  Timer? _recordingTimer;
  bool _recording = false;
  String? _storeError;
  int _revision = 0, _generation = 0, _sequence = 0;

  Future<T> _serial<T>(Future<T> Function() action) {
    final future = _queue.then((_) => action());
    _queue = future.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return future;
  }

  void _notify(String key, Map<String, Object?> data) {
    final session = _session;
    if (session == null) return;
    unawaited(
      session
          .sendToJs(key: key, data: data)
          .then<void>((_) {}, onError: (Object _, StackTrace _) {}),
    );
  }

  static const actionIds = {'web.toggleInterpretation', 'web.toggleSubtitle'};
  static Map<String, Object?> normalize(Object? input) =>
      ShortcutBinding.normalize(input);
  Map<String, Object?> _normalize(Object? input) {
    final binding = normalize(input);
    if (!allowedActions.contains((binding['action'] as Map)['id'])) {
      throw const BridgeFault(
        'ACTION_NOT_FOUND',
        'Action is not approved by the host',
      );
    }
    return binding;
  }

  static String _chord(Map<String, Object?> binding) =>
      jsonEncode(binding['key']);
  List<Map<String, Object?>> _conflicts(Map<String, Object?> binding) => [
    for (final other in _bindings.values)
      if (other['id'] != binding['id'] && _chord(other) == _chord(binding))
        {
          'bindingId': other['id'],
          'label': other['label'],
          'enabled': other['enabled'],
        },
  ];

  Future<void> start() => _serial(() async {
    if (_started || _closed) return;
    _started = true;
    try {
      final saved = await store.read(); // Also acquires the single-owner lock.
      if (saved != null) {
        if (saved['schemaVersion'] != 1 ||
            saved['revision'] is! int ||
            (saved['revision'] as int) < 0 ||
            saved['bindings'] is! List) {
          throw const FormatException('Unsupported saved shortcut settings');
        }
        final restored = <String, Map<String, Object?>>{};
        for (final raw in saved['bindings'] as List) {
          final binding = _normalize(raw);
          if (restored.containsKey(binding['id'])) {
            throw const FormatException('Duplicate id');
          }
          restored[binding['id'] as String] = binding;
        }
        _bindings.addAll(restored);
        _revision = saved['revision'] as int;
      }
      await backend.reset();
      for (final binding in _bindings.values) {
        final id = binding['id'] as String;
        if (_conflicts(binding).isNotEmpty) {
          _errors[id] = 'SHORTCUT_CONFLICT';
        } else if (binding['enabled'] == true) {
          try {
            _handles[id] = await _register(binding);
          } catch (_) {
            _errors[id] = 'HOTKEY_UNAVAILABLE';
          }
        }
      }
    } catch (error) {
      _storeError = '$error';
      _record('initializationFailed', {'error': '$error'});
    }
  });

  void setSession(WebBridgeSession? value) {
    if (identical(value, _session)) return;
    _session = value;
    _generation++;
    _active = false;
    _recording = false;
    _recordingTimer?.cancel();
    _actions = {};
    for (final entry in _pending.values) {
      entry.$3.cancel();
    }
    _pending.clear();
    _lastPress.clear();
  }

  Map<String, Object?> snapshot() => {
    'revision': _revision,
    'cleanupPending': _retiredHandles.length,
    'bindings': [
      for (final binding in _bindings.values)
        {
          ...binding,
          'registrationState': binding['enabled'] != true
              ? 'disabled'
              : _handles.containsKey(binding['id'])
              ? 'registered'
              : 'failed',
          'deliveryState': !_active
              ? 'webNotReady'
              : _actions.contains((binding['action'] as Map)['id'])
              ? 'ready'
              : 'actionUnavailable',
          if (_errors[binding['id']] != null)
            'lastError': _errors[binding['id']],
        },
    ],
    'history': List.of(_history),
    if (_storeError != null) 'storeError': _storeError,
  };

  Future<Object?> call(String key, Object? input) => _serial(() async {
    if (_closed || !_started) {
      throw const BridgeFault(
        'BACKEND_UNAVAILABLE',
        'Shortcut backend is not running',
      );
    }
    if (key == 'shortcut.capabilities') {
      return {
        'backend': 'hotkey_manager',
        'scopes': ['global'],
        'mainWindowOnly': true,
        'available': _storeError == null,
        'actions': allowedActions.toList(),
        'store': 'userLocalFile',
      };
    }
    if (key == 'shortcut.list') return jsonDecode(jsonEncode(snapshot()));
    if (input is! Map) throw const FormatException('Expected data object');
    if (key == 'shortcut.ready') {
      if (_session == null) {
        throw const BridgeFault('WEB_NOT_READY', 'Wait for page load');
      }
      final actions = input['actionIds'];
      if (actions is! List ||
          actions.any((id) => !allowedActions.contains(id))) {
        throw const FormatException('Unknown action');
      }
      _actions = actions.cast<String>().toSet();
      _active = false;
      return {'documentGeneration': _generation, ...snapshot()};
    }
    if (key == 'shortcut.activate') {
      if (_session == null || input['documentGeneration'] != _generation) {
        throw const BridgeFault('STALE_SESSION', 'Page changed');
      }
      _active = true;
      return {'active': true};
    }
    if (key == 'shortcut.complete') {
      final pending = _pending[input['invocationId']];
      if (pending == null ||
          input['documentGeneration'] != _generation ||
          pending.$2 != _generation) {
        return {'accepted': false};
      }
      if (!['succeeded', 'failed', 'skipped'].contains(input['status'])) {
        throw const FormatException('Invalid completion status');
      }
      pending.$3.cancel();
      _pending.remove(input['invocationId']);
      _record('complete', {
        'bindingId': pending.$1,
        'invocationId': input['invocationId'],
        'status': input['status'],
        'result': input['result'],
        'error': input['error'],
      });
      return {'accepted': true};
    }
    if (key == 'shortcut.check') {
      if (input['expectedRevision'] != null &&
          input['expectedRevision'] != _revision) {
        throw const BridgeFault('REVISION_CONFLICT', 'Refresh settings');
      }
      final binding = _normalize(input['binding']);
      final conflicts = _conflicts(binding);
      return {
        'revision': _revision,
        'normalizedKey': binding['key'],
        'canSubmit': conflicts.isEmpty,
        'systemAvailability': 'unknown',
        'conflicts': conflicts,
      };
    }
    if (key == 'shortcut.recording') {
      if (input['paused'] is! bool) {
        throw const FormatException('Expected paused');
      }
      _recordingTimer?.cancel();
      _recording = input['paused'] as bool;
      if (_recording) {
        _recordingTimer = Timer(
          const Duration(seconds: 15),
          () => _recording = false,
        );
      }
      return {'paused': _recording};
    }
    if (_storeError != null) {
      throw const BridgeFault(
        'PERSISTENCE_FAILED',
        'Saved shortcut settings could not be loaded; see logs',
      );
    }
    if (key == 'shortcut.retry') {
      await _cleanup();
      final binding = _bindings[input['id']];
      if (binding == null) throw const FormatException('Unknown binding');
      if (_conflicts(binding).isNotEmpty) {
        throw const BridgeFault(
          'SHORTCUT_CONFLICT',
          'Combination is already configured',
        );
      }
      if (binding['enabled'] == true && !_handles.containsKey(binding['id'])) {
        _handles[binding['id'] as String] = await _register(binding);
        _errors.remove(binding['id']);
      }
      return snapshot();
    }
    if (![
      'shortcut.bind',
      'shortcut.update',
      'shortcut.unbind',
      'shortcut.setEnabled',
    ].contains(key)) {
      throw const BridgeFault('METHOD_NOT_FOUND', 'Unknown shortcut method');
    }
    final operation = input['operationId'];
    if (operation is! String || operation.isEmpty || operation.length > 128) {
      throw const FormatException('Expected operationId');
    }
    final fingerprint = jsonEncode([key, input]);
    final cached = _operations[operation];
    if (cached != null) {
      if (cached.$1 != fingerprint) {
        throw const FormatException('operationId was reused');
      }
      return cached.$2;
    }
    if (input['expectedRevision'] != _revision) {
      throw const BridgeFault(
        'REVISION_CONFLICT',
        'Settings changed; refresh and save again',
      );
    }
    Map<String, Object?>? binding;
    final String id;
    if (key == 'shortcut.bind' || key == 'shortcut.update') {
      binding = _normalize(input['binding']);
      id = binding['id'] as String;
      if ((key == 'shortcut.bind') == _bindings.containsKey(id)) {
        throw const FormatException(
          'Use bind for a new id, update for an existing id',
        );
      }
    } else {
      if (input['id'] is! String) throw const FormatException('Expected id');
      id = input['id'] as String;
      if (!_bindings.containsKey(id)) {
        throw const FormatException('Unknown binding');
      }
      if (key == 'shortcut.setEnabled') {
        if (input['enabled'] is! bool) {
          throw const FormatException('Expected enabled');
        }
        binding = {..._bindings[id]!, 'enabled': input['enabled']};
      }
    }
    if (binding != null && _conflicts(binding).isNotEmpty) {
      throw const BridgeFault(
        'SHORTCUT_CONFLICT',
        'Combination is assigned to another action; check existing bindings',
      );
    }
    final previous = _bindings[id];
    final oldHandle = _handles[id];
    Object? candidate;
    final reuse =
        binding != null &&
        binding['enabled'] == true &&
        oldHandle != null &&
        previous != null &&
        _chord(binding) == _chord(previous);
    if (binding?['enabled'] == true && !reuse) {
      candidate = await _register(binding!);
    }
    final updated = {..._bindings};
    if (binding == null) {
      updated.remove(id);
    } else {
      updated[id] = binding;
    }
    try {
      await store.write({
        'schemaVersion': 1,
        'revision': _revision + 1,
        'bindings': updated.values.toList(),
      });
    } catch (_) {
      if (candidate != null) {
        try {
          await backend.unregister(candidate);
        } catch (_) {
          _retiredHandles.add(candidate);
          _storeError = 'Candidate cleanup failed';
        }
      }
      throw const BridgeFault(
        'PERSISTENCE_FAILED',
        'Not saved; previous settings retained',
      );
    }
    _bindings
      ..clear()
      ..addAll(updated);
    _revision++;
    _errors.remove(id);
    if (!reuse) {
      _handles.remove(id);
      if (candidate != null) _handles[id] = candidate;
      if (oldHandle != null) {
        try {
          await backend.unregister(oldHandle);
        } catch (_) {
          _retiredHandles.add(oldHandle);
          _errors[id] = 'CLEANUP_PENDING';
          _record('cleanupFailed', {'bindingId': id});
        }
      }
    }
    _notify('shortcut.changed', {
      'revision': _revision,
      'bindingIds': [id],
    });
    final result = Map<String, Object?>.from(
      jsonDecode(jsonEncode(snapshot())) as Map,
    );
    _operations[operation] = (fingerprint, result);
    if (_operations.length > 100) _operations.remove(_operations.keys.first);
    _record('changed', {'bindingId': id, 'revision': _revision});
    return result;
  });

  Future<Object> _register(Map<String, Object?> binding) async {
    Object? handle;
    try {
      handle = await backend.register(binding, () {
        if (handle != null && _handles[binding['id']] == handle) {
          unawaited(_pressed(binding['id'] as String));
        }
      });
      return handle;
    } catch (error) {
      _record('registrationFailed', {
        'bindingId': binding['id'],
        'error': '$error',
      });
      throw const BridgeFault(
        'HOTKEY_UNAVAILABLE',
        'System registration failed; the combination may be reserved or in use',
      );
    }
  }

  Future<void> _pressed(String id) async {
    final binding = _bindings[id];
    if (_closed ||
        _recording ||
        binding == null ||
        binding['enabled'] != true) {
      return;
    }
    final now = _clock.elapsedMilliseconds;
    if (now - (_lastPress[id] ?? -10000) < (binding['throttleMs'] as int) ||
        _pending.values.any(
          (entry) =>
              (_bindings[entry.$1]?['action'] as Map?)?['id'] ==
              (binding['action'] as Map)['id'],
        )) {
      return;
    }
    _lastPress[id] = now;
    final session = _session;
    final action = binding['action'] as Map;
    if (!_active || session == null || !_actions.contains(action['id'])) {
      _record('skipped', {'bindingId': id, 'reason': 'WEB_NOT_READY'});
      return;
    }
    final invocation = '$_prefix-${++_sequence}';
    final time = DateTime.now().toUtc();
    final generation = _generation;
    final timer = Timer(const Duration(seconds: 5), () {
      if (_pending.remove(invocation) != null) {
        _record('unknown', {'invocationId': invocation, 'bindingId': id});
      }
    });
    _pending[invocation] = (id, generation, timer);
    _record('fired', {'invocationId': invocation, 'bindingId': id});
    try {
      await session.sendToJs(
        key: 'shortcut.fired',
        data: {
          'invocationId': invocation,
          'bindingId': id,
          'actionId': action['id'],
          'params': action['params'],
          'revision': _revision,
          'documentGeneration': generation,
          'occurredAt': time.toIso8601String(),
          'expiresAt': time.add(const Duration(seconds: 2)).toIso8601String(),
        },
      );
    } catch (error) {
      _pending.remove(invocation)?.$3.cancel();
      _record('deliveryFailed', {
        'invocationId': invocation,
        'bindingId': id,
        'error': '$error',
      });
    }
  }

  void _record(String kind, Map<String, Object?> data) {
    _history.add({
      'kind': kind,
      'at': DateTime.now().toUtc().toIso8601String(),
      ...data,
    });
    if (_history.length > 50) _history.removeAt(0);
    if ([
      'unknown',
      'deliveryFailed',
      'registrationFailed',
      'complete',
    ].contains(kind)) {
      _notify('shortcut.status', {
        'kind': kind,
        'revision': _revision,
        if (data['bindingId'] != null) 'bindingId': data['bindingId'],
      });
    }
    AppLogger.instance.info('Shortcut: $kind', source: 'shortcuts', data: data);
  }

  Future<void> _cleanup() async {
    for (final handle in _retiredHandles.toList()) {
      try {
        await backend.unregister(handle);
        _retiredHandles.remove(handle);
      } catch (_) {
        /* Leave it visible in cleanupPending for another retry. */
      }
    }
  }

  Future<void> close() => _serial(() async {
    _closed = true;
    _recordingTimer?.cancel();
    setSession(null);
    for (final handle in _handles.values.toList()) {
      try {
        await backend.unregister(handle);
      } catch (_) {
        _retiredHandles.add(handle);
      }
    }
    _handles.clear();
    await _cleanup();
    await store.close();
  });
}
