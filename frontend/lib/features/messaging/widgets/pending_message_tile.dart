import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../models/pending_message.dart';

class PendingMessageTile extends StatelessWidget {
  const PendingMessageTile({
    super.key,
    required this.message,
    required this.busy,
    required this.onRetry,
    required this.onDiscard,
  });

  final PendingMessage message;
  final bool busy;
  final VoidCallback onRetry;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);

    final localTime = message.createdAtUtc.toLocal();

    final time = TimeOfDay.fromDateTime(localTime).format(context);

    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        margin: const EdgeInsets.fromLTRB(48, 4, 12, 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(5),
          ),
          border: Border.all(color: colors.primary.withValues(alpha: 0.16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              message.content,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onPrimaryContainer,
                fontSize: 15,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 7),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  time,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    color: colors.onPrimaryContainer.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(width: 4),
                if (busy)
                  Tooltip(
                    message: l10n.messagingSending,
                    child: Icon(
                      Icons.schedule,
                      size: 15,
                      color: colors.onPrimaryContainer,
                    ),
                  )
                else
                  PopupMenuButton<String>(
                    tooltip: l10n.messagingPendingDelivery,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: Icon(
                      Icons.error_outline,
                      size: 17,
                      color: colors.error,
                    ),
                    onSelected: (value) {
                      if (value == 'retry') {
                        onRetry();
                      } else if (value == 'discard') {
                        onDiscard();
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'retry',
                        child: Text(l10n.messagingRetry),
                      ),
                      PopupMenuItem(
                        value: 'discard',
                        child: Text(l10n.messagingDiscard),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
