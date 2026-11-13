import 'package:interpreter_localization/interpreter_localization.dart';

String shortcutMessage(String code) => switch (code) {
  'SHORTCUT_CONFLICT' => t.shortcuts.conflict,
  'HOTKEY_UNAVAILABLE' => t.shortcuts.unavailable,
  'UNSUPPORTED_KEY' => t.shortcuts.unsupportedKey,
  'UNSUPPORTED_SCOPE' => t.shortcuts.unsupportedScope,
  'REVISION_CONFLICT' => t.shortcuts.revision,
  'PERSISTENCE_FAILED' => t.shortcuts.persistence,
  'FORBIDDEN' => t.shortcuts.forbidden,
  'STALE_SESSION' => t.shortcuts.stale,
  'WEB_NOT_READY' => t.shortcuts.notReady,
  'ACTION_NOT_FOUND' => t.shortcuts.actionMissing,
  'BACKEND_UNAVAILABLE' => t.shortcuts.backend,
  'INVALID_REQUEST' => t.shortcuts.invalid,
  'TIMEOUT' => t.shortcuts.timeout,
  'BRIDGE_CLOSED' => t.shortcuts.closed,
  'RECOVERY_REQUIRED' => t.shortcuts.cleanup,
  _ => t.shortcuts.backend,
};
