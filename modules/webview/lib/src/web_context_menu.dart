import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:interpreter_localization/interpreter_localization.dart';

/// The host owns page actions; the browser's default menu is disabled.
class WebContextMenu extends StatefulWidget {
  const WebContextMenu({
    super.key,
    required this.child,
    required this.canGoBack,
    required this.onRefresh,
    required this.onBack,
    this.historyChanges,
    this.enabled = kDebugMode,
    this.onOpenLogs,
  });
  final Widget child;
  final Future<bool> Function() canGoBack;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onBack;
  final Listenable? historyChanges;
  final bool enabled;
  final Future<void> Function()? onOpenLogs;
  @override
  WebContextMenuState createState() => WebContextMenuState();
}

enum _PageAction { refresh, back, logs }

class WebContextMenuState extends State<WebContextMenu> {
  bool _open = false;
  Future<void> showAt(Offset globalPosition) => _show(globalPosition);
  Future<void> _show(Offset globalPosition) async {
    if (!widget.enabled || _open) return;
    _open = true;
    final available = ValueNotifier(false);
    final historyChanges = widget.historyChanges;
    var query = 0;
    var active = true;
    Future<void> updateBack() async {
      final ticket = ++query;
      available.value = false;
      var enabled = false;
      try {
        enabled = await widget.canGoBack().timeout(const Duration(seconds: 2));
      } catch (_) {
        /* Missing or unavailable history stays disabled. */
      }
      if (active && mounted && ticket == query) available.value = enabled;
    }

    void historyChanged() => unawaited(updateBack());
    historyChanges?.addListener(historyChanged);
    try {
      if (!mounted) return;
      historyChanged();
      final overlay =
          Overlay.of(context).context.findRenderObject()! as RenderBox;
      final position = overlay.globalToLocal(globalPosition);
      final text = Translations.of(context).common;
      final action = await showMenu<_PageAction>(
        context: context,
        requestFocus: true,
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xff2b2b2b)
            : const Color(0xfff9f9f9),
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: Colors.black38,
        menuPadding: const EdgeInsets.all(4),
        constraints: const BoxConstraints(minWidth: 200, maxWidth: 260),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xff454545)
                : const Color(0xffdedede),
          ),
        ),
        position: RelativeRect.fromRect(
          Rect.fromLTWH(position.dx, position.dy, 0, 0),
          Offset.zero & overlay.size,
        ),
        items: [
          _DesktopMenuItem(
            value: _PageAction.refresh,
            label: text.refreshPage,
            icon: Icons.refresh_rounded,
          ),
          _DesktopMenuItem(
            value: _PageAction.back,
            availability: available,
            label: text.goBack,
            icon: Icons.arrow_back_rounded,
          ),
          if (widget.onOpenLogs != null) ...[
            const PopupMenuDivider(height: 8),
            _DesktopMenuItem(
              value: _PageAction.logs,
              label: text.openLogs,
              icon: Icons.article_outlined,
            ),
          ],
        ],
      );
      if (!mounted) return;
      if (action == _PageAction.refresh) await widget.onRefresh();
      if (action == _PageAction.back && await widget.canGoBack() && mounted) {
        await widget.onBack();
      }
      if (action == _PageAction.logs) await widget.onOpenLogs?.call();
    } catch (error) {
      debugPrint('Web page menu action failed: $error');
    } finally {
      active = false;
      historyChanges?.removeListener(historyChanged);
      available.dispose();
      _open = false;
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (event) {
      if (widget.enabled &&
          event.kind == PointerDeviceKind.mouse &&
          event.buttons == kSecondaryMouseButton) {
        unawaited(_show(event.position));
      }
    },
    child: widget.child,
  );
}

class _DesktopMenuItem extends PopupMenuItem<_PageAction> {
  const _DesktopMenuItem({
    required super.value,
    required this.label,
    required this.icon,
    this.availability,
  }) : super(
         height: 32,
         padding: const EdgeInsets.symmetric(horizontal: 10),
         child: const SizedBox.shrink(),
       );
  final String label;
  final IconData icon;
  final ValueListenable<bool>? availability;
  @override
  bool get enabled => availability?.value ?? true;
  @override
  PopupMenuItemState<_PageAction, _DesktopMenuItem> createState() =>
      _DesktopMenuItemState();
}

class _DesktopMenuItemState
    extends PopupMenuItemState<_PageAction, _DesktopMenuItem> {
  void changed() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    widget.availability?.addListener(changed);
    if (kDebugMode &&
        const bool.fromEnvironment('WEB_CONTEXT_MENU_SMOKE_TEST')) {
      debugPrint(
        'WEB_CONTEXT_MENU_SMOKE: item=${widget.value?.name} release=$kReleaseMode',
      );
    }
  }

  @override
  void dispose() {
    widget.availability?.removeListener(changed);
    super.dispose();
  }

  @override
  Widget buildChild() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final foreground = widget.enabled
        ? (dark ? const Color(0xfff2f2f2) : const Color(0xff202020))
        : (dark ? const Color(0xff808080) : const Color(0xff9a9a9a));
    return Row(
      children: [
        Icon(widget.icon, size: 16, color: foreground),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            widget.label,
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: foreground,
            ),
          ),
        ),
      ],
    );
  }
}

/// Suppress page-defined menus as well, without changing the Web source.
const webContextMenuHandlerName = '__interpreterContextMenu';
const suppressPageContextMenuScript = r'''
window.addEventListener('contextmenu', function(event) {
  event.preventDefault();
  event.stopImmediatePropagation();
  if (window.__INTERPRETER_DEBUG__ !== true) return;
  const bridge = window.flutter_inappwebview;
  if (bridge && typeof bridge.callHandler === 'function') {
    bridge.callHandler('__interpreterContextMenu', {
      x: event.clientX, y: event.clientY
    }).catch(function() {});
  }
}, true);
''';
