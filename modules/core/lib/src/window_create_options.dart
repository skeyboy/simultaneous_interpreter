import 'dart:convert';

/// Window bounds are physical pixels; data is a per-window JSON snapshot.
class WindowCreateOptions {
  const WindowCreateOptions({
    this.title = 'Simultaneous Interpreter · Secondary window',
    this.width = 1100,
    this.height = 720,
    this.x,
    this.y,
    this.alwaysOnTop = false,
    this.data,
  });
  final String title;
  final int width;
  final int height;
  final int? x;
  final int? y;
  final bool alwaysOnTop;
  final Object? data;

  factory WindowCreateOptions.fromJson(Object? input) {
    if (input == null) return const WindowCreateOptions();
    if (input is! Map)
      throw const FormatException('Expected window options object');
    const keys = {'title', 'width', 'height', 'x', 'y', 'alwaysOnTop', 'data'};
    if (input.keys.any((key) => !keys.contains(key))) {
      throw const FormatException('Unknown window option');
    }
    int integer(String key, int fallback, int min, int max) {
      final value = input.containsKey(key) ? input[key] : fallback;
      if (value is! num ||
          !value.isFinite ||
          value != value.truncateToDouble() ||
          value < min ||
          value > max) {
        throw FormatException('Invalid $key');
      }
      return value.toInt();
    }

    final title = input.containsKey('title')
        ? input['title']
        : 'Simultaneous Interpreter · Secondary window';
    if (title is! String ||
        title.trim().isEmpty ||
        title.length > 128 ||
        title.contains('\u0000')) {
      throw const FormatException('Invalid title');
    }
    final pinned = input.containsKey('alwaysOnTop')
        ? input['alwaysOnTop']
        : false;
    if (pinned is! bool) throw const FormatException('Invalid alwaysOnTop');
    // Snapshot JSON data instead of sharing the mutable caller object.
    Object? data;
    try {
      data = jsonDecode(jsonEncode(input['data']));
    } catch (_) {
      throw const FormatException('Expected JSON data');
    }
    return WindowCreateOptions(
      title: title,
      width: integer('width', 1100, 320, 4096),
      height: integer('height', 720, 240, 2160),
      x: input.containsKey('x') ? integer('x', 0, -32768, 32767) : null,
      y: input.containsKey('y') ? integer('y', 0, -32768, 32767) : null,
      alwaysOnTop: pinned,
      data: data,
    );
  }
  Map<String, Object?> toJson() => {
    'title': title,
    'width': width,
    'height': height,
    if (x != null) 'x': x,
    if (y != null) 'y': y,
    'alwaysOnTop': alwaysOnTop,
    'data': data,
  };
}
