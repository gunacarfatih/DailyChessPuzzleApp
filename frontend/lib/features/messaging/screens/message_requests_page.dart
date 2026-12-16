import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../../providers/auth_provider.dart';

import '../models/messaging_models.dart';
import '../providers/messaging_provider.dart';

import 'chat_page.dart';

class MessageRequestsPage extends StatefulWidget {
  const MessageRequestsPage({super.key});

  @override
  State<MessageRequestsPage> createState() => _MessageRequestsPageState();
}

class _MessageRequestsPageState extends State<MessageRequestsPage> {
  bool _incoming = true;

  Future<void> _refresh() async {
    final provider = context.read<MessagingProvider>();

    if (_incoming) {
      await provider.loadIncoming();
    } else {
      await provider.loadOutgoing();
    }
  }

  Future<void> _perform(Future<bool> Function() action) async {
    final success = await action();

    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).messagingOperationFailed),
        ),
      );
    }
  }

  Future<void> _open(MessageRequestItem item) async {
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

          return ChangeNotifierProvider.value(
            value: provider,
            child: ChatPage(
              conversationId: item.conversationId,
              username: item.user.username,
            ),
          );
        },
      ),
    );

    if (mounted &&
        context.read<AuthProvider>().sessionGeneration == generation) {
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MessagingProvider>();

    final items = _incoming
        ? provider.incomingRequests
        : provider.outgoingRequests;

    final section = _incoming
        ? MessagingSection.incoming
        : MessagingSection.outgoing;

    final loading = provider.isLoading(section);
    final failed = provider.errorFor(section) != null;

    final hasMore = _incoming
        ? provider.hasMoreIncoming
        : provider.hasMoreOutgoing;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context).messagingRequests),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: true,
                  label: Text(AppLocalizations.of(context).messagingIncoming),
                ),
                ButtonSegment(
                  value: false,
                  label: Text(AppLocalizations.of(context).messagingOutgoing),
                ),
              ],
              selected: {_incoming},
              onSelectionChanged: (values) {
                setState(() => _incoming = values.first);
                _refresh();
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                children: [
                  if (loading && items.isEmpty)
                    Center(child: CircularProgressIndicator())
                  else if (failed && items.isEmpty)
                    TextButton(
                      onPressed: _refresh,
                      child: Text(
                        AppLocalizations.of(context)
                            .messagingRequestsLoadFailed,
                      ),
                    )
                  else if (items.isEmpty)
                    Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          AppLocalizations.of(context).messagingNoRequests,
                        ),
                      ),
                    ),
                  for (final item in items)
                    Card(
                      key: ValueKey(item.requestId),
                      child: Column(
                        children: [
                          ListTile(
                            leading: CircleAvatar(
                              child: Icon(Icons.person_outline),
                            ),
                            title: Text(item.user.username),
                            subtitle: Text(
                              DateFormat.yMMMd(
                                Localizations.localeOf(context).toLanguageTag(),
                              ).format(item.createdAtUtc.toLocal()),
                            ),
                            onTap: () => _open(item),
                          ),
                          if (item.status.isPending)
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Wrap(
                                spacing: 8,
                                children: [
                                  if (_incoming) ...[
                                    FilledButton(
                                      onPressed: provider.isMutating
                                          ? null
                                          : () => _perform(
                                              () => provider.acceptRequest(
                                                item.requestId,
                                              ),
                                            ),
                                      child: Text(
                                        AppLocalizations.of(context)
                                            .messagingAccept,
                                      ),
                                    ),
                                    OutlinedButton(
                                      onPressed: provider.isMutating
                                          ? null
                                          : () => _perform(
                                              () => provider.rejectRequest(
                                                item.requestId,
                                              ),
                                            ),
                                      child: Text(
                                        AppLocalizations.of(context)
                                            .messagingReject,
                                      ),
                                    ),
                                  ] else
                                    OutlinedButton(
                                      onPressed: provider.isMutating
                                          ? null
                                          : () => _perform(
                                              () => provider.cancelRequest(
                                                item.requestId,
                                              ),
                                            ),
                                      child: Text(
                                        AppLocalizations.of(context)
                                            .messagingCancelRequest,
                                      ),
                                    ),
                                ],
                              ),
                            )
                          else
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(item.status.name),
                            ),
                        ],
                      ),
                    ),
                  if (items.isNotEmpty && hasMore)
                    TextButton(
                      onPressed: loading
                          ? null
                          : () {
                              if (_incoming) {
                                provider.loadIncoming(append: true);
                              } else {
                                provider.loadOutgoing(append: true);
                              }
                            },
                      child: Text(
                        loading
                            ? AppLocalizations.of(context).messagingLoading
                            : AppLocalizations.of(context).messagingLoadMore,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
