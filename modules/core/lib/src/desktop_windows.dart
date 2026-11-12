import 'window_create_options.dart';
import 'window_size_options.dart';

/// Platform contract; implementations live in the desktop host.
abstract interface class DesktopWindows {
  Future<Map<String, Object?>> openLogs();
  Future<Map<String, Object?>> open([
    WindowCreateOptions options = const WindowCreateOptions(),
  ]);
  Future<Map<String, Object?>> setAlwaysOnTop(bool enabled);
  Future<Map<String, Object?>> setSize(WindowSizeOptions options);
  Future<void> startDragging();
  Future<Map<String, Object?>> getState();
  Future<Map<String, Object?>> getContext();
}
