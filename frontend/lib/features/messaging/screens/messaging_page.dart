import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../providers/auth_provider.dart';

import '../providers/messaging_provider.dart';
import 'conversation_list_page.dart';

class MessagingPage extends StatelessWidget {
  const MessagingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<MessagingProvider?>();
    final l10n = AppLocalizations.of(context);

    if (!auth.isLoggedIn || provider == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.socialMessages)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.chat_bubble_outline, size: 64),
                const SizedBox(height: 20),
                Text(l10n.socialSignInRequired, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      );
    }

    return ChangeNotifierProvider<MessagingProvider>.value(
      value: provider,
      child: const ConversationListPage(),
    );
  }
}
