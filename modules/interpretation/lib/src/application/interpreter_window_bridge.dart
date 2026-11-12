import 'package:interpreter_core/interpreter_core.dart';
import 'package:interpreter_web_bridge/interpreter_web_bridge.dart';
import 'package:interpreter_logging/logging.dart';

/// Install the positional-argument API used by the interpreter web page.
void registerInterpreterWindowHandlers(
  BridgeRegistry registry,
  DesktopWindows windows, {
  void Function(String mode)? onModeChanged,
  Future<Map<String, Object?>> Function(WindowSizeOptions options)?
  resizeWindow,
}) {
  for (final name in ['interpreterSetPinned', 'interpreterSetWindowSize']) {
    if (registry.contains(name))
      throw StateError('Duplicate JavaScript handler: $name');
  }
  registry.registerRawCallback('interpreterSetPinned', (arguments) {
    if (arguments.length != 1 || arguments.single is! bool) {
      throw const FormatException('interpreterSetPinned expects one bool');
    }
    return windows.setAlwaysOnTop(arguments.single as bool);
  });
  registry.registerRawCallback('interpreterSetWindowSize', (arguments) async {
    try {
      if (arguments.length != 1) {
        throw const FormatException(
          'interpreterSetWindowSize expects one object',
        );
      }
      final options = WindowSizeOptions.fromJson(arguments.single);
      final state = await (resizeWindow ?? windows.setSize)(options);
      // Partial updates must not accidentally switch Flutter's chrome to normal.
      final mode = state['mode'] ?? options.mode;
      if (mode is String) onModeChanged?.call(mode);
      AppLogger.instance.debug(
        'interpreterSetWindowSize applied',
        source: 'bridge.window',
        data: state,
      );
      return state;
    } catch (error) {
      AppLogger.instance.write(
        'warning',
        'interpreterSetWindowSize rejected',
        source: 'bridge.window',
        data: {'arguments': arguments},
        error: error,
      );
      rethrow;
    }
  });
}
