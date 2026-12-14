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
    return Card(
      margin: const EdgeInsets.fromLTRB(48, 4, 12, 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message.request.content),
            SizedBox(height: 8),
            Row(
              children: [
                Icon(busy ? Icons.schedule : Icons.error_outline, size: 16),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    busy
                        ? AppLocalizations.of(context).messagingSending
                        : AppLocalizations.of(context).messagingPendingDelivery,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
                IconButton(
                  tooltip: AppLocalizations.of(context).messagingRetry,
                  onPressed: busy ? null : onRetry,
                  icon: Icon(Icons.refresh),
                ),
                IconButton(
                  tooltip: AppLocalizations.of(context).messagingDiscard,
                  onPressed: busy ? null : onDiscard,
                  icon: Icon(Icons.close),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
