import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

import 'package:intl/intl.dart';

import '../models/messaging_models.dart';

class ConversationTile extends StatelessWidget {
  const ConversationTile({super.key, required this.item, required this.onTap});

  final ConversationListItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final username =
        item.otherUser?.username ??
        AppLocalizations.of(context).messagingUnavailableUser;
    final message = item.lastMessage;

    final preview = message == null
        ? AppLocalizations.of(context).messagingNoMessages
        : message.isDeleted
        ? AppLocalizations.of(context).messagingMessageDeleted
        : message.isSystemMessage
        ? AppLocalizations.of(context).messagingSystemMessage
        : message.content ?? '';

    final time = DateFormat.Md(Localizations.localeOf(context).toLanguageTag())
        .add_Hm()
        .format(item.updatedAtUtc.toLocal());

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: CircleAvatar(
        radius: 25,
        child: Text(
          username.isEmpty ? '?' : username.substring(0, 1).toUpperCase(),
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              username,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: item.unreadCount > 0
                    ? FontWeight.bold
                    : FontWeight.w500,
              ),
            ),
          ),
          if (item.isMuted) Icon(Icons.notifications_off_outlined, size: 16),
        ],
      ),
      subtitle: Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(time, style: Theme.of(context).textTheme.labelSmall),
          if (item.unreadCount > 0) ...[
            SizedBox(height: 6),
            Badge(
              label: Text(
                item.unreadCount > 99 ? '99+' : '${item.unreadCount}',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
