import 'package:flutter/material.dart';
import 'package:interpreter_localization/interpreter_localization.dart';

class MicrophonePermissionDialog extends StatelessWidget {
  const MicrophonePermissionDialog({
    super.key,
    required this.origin,
    required this.blocked,
    required this.unknownStatus,
    required this.onDeny,
    required this.onAllow,
    required this.onSettings,
  });

  final String origin;
  final bool blocked;
  final bool unknownStatus;
  final VoidCallback onDeny;
  final VoidCallback onAllow;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final strings = Translations.of(context).microphonePermission;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return AlertDialog(
      constraints: const BoxConstraints(maxWidth: 420),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      actionsOverflowButtonSpacing: 8,
      scrollable: true,
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            blocked ? Icons.mic_off_outlined : Icons.mic_none_outlined,
            color: blocked ? colors.error : colors.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              blocked ? strings.blockedTitle : strings.title,
              style: theme.textTheme.titleLarge,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.request(origin: origin),
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
          ),
          const SizedBox(height: 12),
          Text(
            blocked ? strings.blockedDescription : strings.description,
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.5,
              color: colors.onSurfaceVariant,
            ),
          ),
          if (!blocked && unknownStatus) ...[
            const SizedBox(height: 8),
            Text(
              strings.unknownStatus,
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.5,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onSettings,
            icon: const Icon(Icons.settings_outlined, size: 18),
            label: Text(strings.openSettings),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              alignment: Alignment.centerLeft,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          autofocus: true,
          onPressed: onDeny,
          child: Text(blocked ? strings.close : strings.deny),
        ),
        if (!blocked)
          FilledButton(onPressed: onAllow, child: Text(strings.allow)),
      ],
    );
  }
}
