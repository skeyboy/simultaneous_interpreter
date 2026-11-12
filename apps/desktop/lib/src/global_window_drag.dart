import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:interpreter_logging/logging.dart';
import 'package:interpreter_webview/interpreter_webview.dart';

/// Desktop chrome/background dragging; WebViews handle DOM hit testing themselves.
class GlobalWindowDrag extends StatefulWidget {
  const GlobalWindowDrag({
    super.key,
    required this.onStart,
    required this.child,
  });
  final Future<void> Function() onStart;
  final Widget child;
  @override
  State<GlobalWindowDrag> createState() => _GlobalWindowDragState();
}

class _GlobalWindowDragState extends State<GlobalWindowDrag> {
  Offset? origin;
  int? pointer;
  void reset() {
    origin = null;
    pointer = null;
  }

  void down(PointerDownEvent event) {
    reset();
    if (event.kind != PointerDeviceKind.mouse ||
        event.buttons != kPrimaryMouseButton) {
      return;
    }
    final hits = HitTestResult();
    WidgetsBinding.instance.hitTestInView(hits, event.position, event.viewId);
    for (final hit in hits.path) {
      final target = hit.target;
      if (target is RenderMetaData &&
          target.metaData == AssetWebView.windowDragMetadata) {
        return;
      }
      if (target is RenderEditable) return;
      if (target is RenderAbstractViewport) {
        final offset = target is RenderViewport
            ? target.offset
            : target is RenderShrinkWrappingViewport
            ? target.offset
            : null;
        if (offset is! ScrollPosition ||
            !offset.hasContentDimensions ||
            offset.maxScrollExtent > offset.minScrollExtent) {
          return;
        }
      }
      if (target is RenderSemanticsGestureHandler &&
          (target.onTap != null ||
              target.onLongPress != null ||
              target.onHorizontalDragUpdate != null ||
              target.onVerticalDragUpdate != null)) {
        return;
      }
      if (target is RenderSemanticsAnnotations) {
        final semantics = target.properties;
        if (semantics.button == true ||
            semantics.textField == true ||
            semantics.slider == true ||
            semantics.link == true) {
          return;
        }
      }
    }
    origin = event.position;
    pointer = event.pointer;
  }

  Future<void> move(PointerMoveEvent event) async {
    if (pointer != event.pointer || origin == null) return;
    if ((event.buttons & kPrimaryMouseButton) == 0) {
      reset();
      return;
    }
    if ((event.position - origin!).distance < 6) return;
    reset();
    try {
      await widget.onStart();
    } catch (error, stack) {
      AppLogger.instance.error(
        'Window drag failed',
        source: 'windows',
        error: error,
        stackTrace: stack,
      );
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: down,
    onPointerMove: move,
    onPointerUp: (_) => reset(),
    onPointerCancel: (_) => reset(),
    child: widget.child,
  );
}
