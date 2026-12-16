import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';

import '../providers/messaging_provider.dart';
import '../widgets/conversation_tile.dart';

import 'chat_page.dart';
import 'message_requests_page.dart';

class ConversationListPage extends StatelessWidget {
  const ConversationListPage({super.key});

  Future<void> _open(BuildContext context, Widget page) async {
    final provider = context.read<MessagingProvider>();
    final generation = provider.sessionGeneration;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) {
          final auth = routeContext.watch<AuthProvider>();

          if (!auth.isLoggedIn || auth.sessionGeneration != generation) {
            final route = ModalRoute.of(routeContext);
            final navigator = Navigator.of(routeContext);

            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!routeContext.mounted ||
                  !navigator.mounted ||
                  route == null ||
                  !route.isActive) {
                return;
              }

              navigator.removeRoute(route);
            });

            return const Scaffold(body: SizedBox.shrink());
          }

          return ChangeNotifierProvider.value(value: provider, child: page);
        },
      ),
    );

    if (context.mounted &&
        context.read<AuthProvider>().sessionGeneration == generation) {
      await provider.refreshInbox();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MessagingProvider>();
    final loading = provider.isLoading(MessagingSection.conversations);
    final failed = provider.errorFor(MessagingSection.conversations) != null;

    final items = provider.conversations;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context).socialMessages),
        actions: [
          IconButton(
            tooltip: AppLocalizations.of(context).messagingRequests,
            onPressed: () => _open(context, MessageRequestsPage()),
            icon: Badge(
              isLabelVisible: provider.pendingRequestCount > 0,
              label: Text('${provider.pendingRequestCount}'),
              child: Icon(Icons.mark_chat_unread_outlined),
            ),
          ),
          IconButton(
            tooltip: AppLocalizations.of(context).messagingRefresh,
            onPressed: loading ? null : provider.refreshInbox,
            icon: Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: provider.refreshInbox,
        child: ListView(
          physics: AlwaysScrollableScrollPhysics(),
          children: [
            if (loading && items.isEmpty)
              Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (failed && items.isEmpty)
              Center(
                child: TextButton(
                  onPressed: provider.loadConversations,
                  child: Text(
                    AppLocalizations.of(context).messagingMessagesLoadFailed,
                  ),
                ),
              )
            else if (items.isEmpty)
              Padding(
                padding: EdgeInsets.all(40),
                child: Column(
                  children: [
                    Icon(Icons.forum_outlined, size: 64),
                    SizedBox(height: 16),
                    Text(AppLocalizations.of(context).messagingNoConversations),
                  ],
                ),
              ),
            for (final item in items)
              ConversationTile(
                key: ValueKey(item.conversationId),
                item: item,
                onTap: () => _open(
                  context,
                  ChatPage(
                    conversationId: item.conversationId,
                    username:
                        item.otherUser?.username ??
                        AppLocalizations.of(context).messagingConversation,
                  ),
                ),
              ),
            if (items.isNotEmpty && (provider.hasMoreConversations || failed))
              Center(
                child: TextButton(
                  onPressed: loading
                      ? null
                      : () => provider.loadConversations(append: true),
                  child: Text(
                    loading
                        ? AppLocalizations.of(context).messagingLoading
                        : AppLocalizations.of(context).messagingLoadMore,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
