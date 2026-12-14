import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

import '../models/message.dart';
import '../providers/messaging_provider.dart';

enum MessageAction { edit, deleteForEveryone, deleteForSelf, report }

Future<MessageAction?> showMessageActions(
  BuildContext context,
  MessagingProvider provider,
  Message message,
) {
  return showModalBottomSheet<MessageAction>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (provider.canEditMessage(message))
            ListTile(
              leading: Icon(Icons.edit_outlined),
              title: Text(AppLocalizations.of(context).messagingEditMessage),
              onTap: () => Navigator.pop(sheetContext, MessageAction.edit),
            ),
          if (provider.canDeleteForEveryone(message))
            ListTile(
              leading: Icon(Icons.delete_forever_outlined),
              title: Text(AppLocalizations.of(context).messagingDeleteEveryone),
              onTap: () =>
                  Navigator.pop(sheetContext, MessageAction.deleteForEveryone),
            ),
          if (provider.canDeleteForSelf(message))
            ListTile(
              leading: Icon(Icons.delete_outline),
              title: Text(AppLocalizations.of(context).messagingDeleteSelf),
              onTap: () =>
                  Navigator.pop(sheetContext, MessageAction.deleteForSelf),
            ),
          if (provider.canReportMessage(message))
            ListTile(
              leading: Icon(Icons.flag_outlined),
              title: Text(AppLocalizations.of(context).messagingReportMessage),
              onTap: () => Navigator.pop(sheetContext, MessageAction.report),
            ),
        ],
      ),
    ),
  );
}
