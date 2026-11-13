import 'package:flutter/services.dart';

import '../application/web_shortcut_coordinator.dart';
import '../domain/web_shortcut_configuration.dart';

class WindowsWebShortcutBackend implements WebShortcutBackend {
  static const channel = MethodChannel('interpreter/shortcuts');
  @override
  Future<Map<String, Object?>> replace(
    int generation,
    List<WebShortcutBinding> bindings,
  ) async {
    final result = await channel.invokeMapMethod<String, Object?>(
      'page.replace',
      {
        'generation': generation,
        'bindings': bindings.map((binding) => binding.toNative()).toList(),
      },
    );
    return result ?? const WebShortcutFault('backend_unavailable').result;
  }
}
