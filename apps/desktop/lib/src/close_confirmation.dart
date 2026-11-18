import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:interpreter_localization/interpreter_localization.dart';

/// One pending decision per main window, including during startup transitions.
class CloseConfirmationController extends ChangeNotifier {
  Completer<Map<String, Object?>>? _pending;
  bool get isOpen => _pending != null;

  Future<Map<String, Object?>> request() {
    if (_pending != null) return _pending!.future;
    final pending = Completer<Map<String, Object?>>();
    _pending = pending;
    notifyListeners();
    return pending.future;
  }

  void finish(String action, {bool skipConfirmation = false}) {
    final pending = _pending;
    if (pending == null) return;
    _pending = null;
    pending.complete({
      'action': action,
      'skipConfirmation': action == 'hide' && skipConfirmation,
    });
    notifyListeners();
  }

  Widget build(BuildContext context, Widget? child) => ListenableBuilder(
    listenable: this,
    builder: (context, _) => Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: isOpen,
          child: child ?? const SizedBox.shrink(),
        ),
        if (isOpen) ...[
          const ModalBarrier(dismissible: false, color: Colors.black38),
          BlockSemantics(child: _CloseConfirmationDialog(onFinish: finish)),
        ],
      ],
    ),
  );
}

class _CloseConfirmationDialog extends StatefulWidget {
  const _CloseConfirmationDialog({required this.onFinish});
  final void Function(String action, {bool skipConfirmation}) onFinish;

  @override
  State<_CloseConfirmationDialog> createState() =>
      _CloseConfirmationDialogState();
}

class _CloseConfirmationDialogState extends State<_CloseConfirmationDialog> {
  bool skipConfirmation = false;

  @override
  Widget build(BuildContext context) {
    final strings = Translations.of(context).closeConfirmation;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            widget.onFinish('cancel'),
      },
      child: FocusScope(
        autofocus: true,
        child: AlertDialog(
          scrollable: true,
          constraints: const BoxConstraints(maxWidth: 480),
          title: Text(
            AppBranding.inText(
              strings.title,
              Translations.of(context).appTitle,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(strings.description),
              const SizedBox(height: 16),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(strings.skipForSession),
                subtitle: Text(strings.skipForSessionHint),
                value: skipConfirmation,
                onChanged: (value) =>
                    setState(() => skipConfirmation = value ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              autofocus: true,
              onPressed: () => widget.onFinish('cancel'),
              child: Text(strings.cancel),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () => widget.onFinish('exit'),
              child: Text(strings.exit),
            ),
            FilledButton(
              onPressed: () =>
                  widget.onFinish('hide', skipConfirmation: skipConfirmation),
              child: Text(strings.minimizeToTray),
            ),
          ],
        ),
      ),
    );
  }
}
