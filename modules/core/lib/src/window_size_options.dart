/// Client area size in logical pixels (96 DPI), independent of window chrome.
class WindowSizeOptions {
  const WindowSizeOptions({
    this.width,
    this.height,
    this.mode,
    this.resizable,
    this.x,
    this.y,
  });
  final int? width;
  final int? height;
  final String? mode;
  final bool? resizable;
  final int? x;
  final int? y;

  factory WindowSizeOptions.fromJson(Object? input) {
    if (input is! Map ||
        input.keys.any(
          (key) =>
              !{'width', 'height', 'mode', 'resizable', 'x', 'y'}.contains(key),
        )) {
      throw const FormatException('Expected width, height and mode');
    }
    final mode = input['mode'];
    if (input.containsKey('resizable') && input['resizable'] is! bool) {
      throw const FormatException('resizable must be bool');
    }
    if (input.containsKey('mode') && mode != 'normal' && mode != 'floating') {
      throw const FormatException('mode must be normal or floating');
    }
    int? dimension(String key, int minimum, int maximum) {
      if (!input.containsKey(key)) return null;
      final value = input[key];
      if (value is! num ||
          !value.isFinite ||
          value != value.truncateToDouble() ||
          value < minimum ||
          value > maximum) {
        throw FormatException(
          '$key must be an integer between $minimum and $maximum',
        );
      }
      return value.toInt();
    }

    return WindowSizeOptions(
      width: dimension('width', mode == 'normal' ? 320 : 160, 4096),
      height: dimension('height', 120, 2160),
      mode: mode as String?,
      resizable: input['resizable'] as bool?,
      x: dimension('x', -32768, 32767),
      y: dimension('y', -32768, 32767),
    );
  }

  Map<String, Object?> toJson() => {
    if (width != null) 'width': width,
    if (height != null) 'height': height,
    if (mode != null) 'mode': mode,
    if (resizable != null) 'resizable': resizable,
    if (x != null) 'x': x,
    if (y != null) 'y': y,
  };
}
