import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

import 'package:intl/intl.dart';

import '../models/message.dart';
import '../../battle/widgets/battle_message_card.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    this.onLongPress,
    this.deliveryIcon,
    this.isRead = false,
  });

  final Message message;
  final VoidCallback? onLongPress;
  final IconData? deliveryIcon;
  final bool isRead;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final deleted = message.isDeleted;
    final system = message.isSystemMessage;
    final mine = message.isMine;

    final background = system
        ? colors.surfaceContainerHighest
        : mine
        ? colors.primaryContainer
        : colors.surfaceContainerHigh;

    final foreground = mine && !system
        ? colors.onPrimaryContainer
        : colors.onSurface;

    final content = deleted
        ? AppLocalizations.of(context).messagingMessageDeleted
        : system
        ? AppLocalizations.of(context).messagingSystemMessage
        : message.content ?? '';

    final time = DateFormat.Hm(Localizations.localeOf(context).toLanguageTag())
        .format(message.createdAtUtc.toLocal());

    return Align(
      alignment: system
          ? Alignment.center
          : mine
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: (MediaQuery.sizeOf(context).width * 0.78)
                .clamp(0.0, 560.0)
                .toDouble(),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          decoration: BoxDecoration(
            color: background,
            borderRadius: system
                ? BorderRadius.circular(16)
                : BorderRadius.only(
                    topLeft: const Radius.circular(20),
                    topRight: const Radius.circular(20),
                    bottomLeft: Radius.circular(mine ? 20 : 5),
                    bottomRight: Radius.circular(mine ? 5 : 20),
                  ),
            border: Border.all(
              color: mine && !system
                  ? colors.primary.withValues(alpha: 0.16)
                  : colors.outlineVariant.withValues(alpha: 0.65),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!deleted &&
                  (message.type.name == 'battleInvite' ||
                      message.type.name == 'battleResult'))
                BattleMessageCard(message: message)
              else
                Text(
                  content,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: foreground,
                    fontSize: 15,
                    height: 1.4,
                    fontStyle: deleted || system
                        ? FontStyle.italic
                        : FontStyle.normal,
                  ),
                ),
              const SizedBox(height: 7),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (message.editedAtUtc != null && !deleted)
                    Text(
                      '${AppLocalizations.of(context).messagingEdited} · ',
                      style: theme.textTheme.labelSmall,
                    ),
                  Text(
                    time,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: foreground.withValues(alpha: 0.75),
                      fontSize: 10,
                    ),
                  ),
                  if (mine && deliveryIcon != null && !deleted) ...[
                    SizedBox(width: 4),
                    Icon(
                      deliveryIcon,
                      size: 15,
                      color: isRead
                          ? Colors.blue
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
