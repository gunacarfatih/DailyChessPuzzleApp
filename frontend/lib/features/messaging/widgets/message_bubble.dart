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
            maxWidth: MediaQuery.sizeOf(context).width * 0.78,
          ),
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(16),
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
                    fontStyle: deleted || system
                        ? FontStyle.italic
                        : FontStyle.normal,
                  ),
                ),
              SizedBox(height: 5),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (message.editedAtUtc != null && !deleted)
                    Text(
                      '${AppLocalizations.of(context).messagingEdited} · ',
                      style: theme.textTheme.labelSmall,
                    ),
                  Text(time, style: theme.textTheme.labelSmall),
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
