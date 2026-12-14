import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/friend_request_item.dart';
import '../providers/friendship_provider.dart';
import '../widgets/social_list_state.dart';
import '../widgets/social_user_tile.dart';
import 'social_user_detail_page.dart';

class FriendRequestsPage extends StatefulWidget {
  const FriendRequestsPage({super.key});

  @override
  State<FriendRequestsPage> createState() => _FriendRequestsPageState();
}

class _FriendRequestsPageState extends State<FriendRequestsPage> {
  bool _incoming = true;

  Future<void> _refresh() async {
    final provider = context.read<FriendshipProvider>();

    if (_incoming) {
      await provider.loadIncoming();
    } else {
      await provider.loadOutgoing();
    }
  }

  Future<void> _perform(Future<bool> Function() action) async {
    final success = await action();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? AppLocalizations.of(context).socialOperationCompleted
              : AppLocalizations.of(context).socialOperationFailed,
        ),
      ),
    );
  }

  Future<void> _confirm(
    String title,
    String username,
    Future<bool> Function() action,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(username),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppLocalizations.of(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(AppLocalizations.of(context).confirm),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _perform(action);
    }
  }

  Widget _requestCard(FriendshipProvider provider, FriendRequestItem request) {
    final locale = Localizations.localeOf(context).toString();

    final formatter = DateFormat.yMMMd(locale).add_jm();

    final busy = provider.isMutating;
    final pending = request.status.isPending;

    final incoming = _incoming;

    return Column(
      key: ValueKey(request.requestId),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SocialUserTile(
          user: request.user,
          subtitle: Text(
            [
              AppLocalizations.of(
                context,
              ).socialSentAt(formatter.format(request.createdAtUtc.toLocal())),
              AppLocalizations.of(context).socialExpiresAt(
                formatter.format(request.expiresAtUtc.toLocal()),
              ),
            ].join('\n'),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => openSocialUserDetail(context, request.user),
        ),
        if (pending)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: incoming
                ? Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: busy
                              ? null
                              : () => _perform(
                                  () =>
                                      provider.acceptRequest(request.requestId),
                                ),
                          icon: const Icon(Icons.check),
                          label: Text(
                            AppLocalizations.of(context).socialAccept,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: busy
                              ? null
                              : () => _confirm(
                                  AppLocalizations.of(context)
                                      .socialRejectQuestion,
                                  request.user.username,
                                  () =>
                                      provider.rejectRequest(request.requestId),
                                ),
                          icon: const Icon(Icons.close),
                          label: Text(
                            AppLocalizations.of(context).socialReject,
                          ),
                        ),
                      ),
                    ],
                  )
                : OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () => _confirm(
                            AppLocalizations.of(context)
                                .socialCancelRequestQuestion,
                            request.user.username,
                            () => provider.cancelRequest(request.requestId),
                          ),
                    icon: const Icon(Icons.close),
                    label: Text(
                      AppLocalizations.of(context).socialCancelRequest,
                    ),
                  ),
          ),
        const Divider(height: 1),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FriendshipProvider>();

    final section = _incoming
        ? FriendshipSection.incoming
        : FriendshipSection.outgoing;

    final requests = _incoming
        ? provider.incomingRequests
        : provider.outgoingRequests;

    final loading = provider.isLoading(section);
    final error = provider.errorFor(section);

    final hasMore = _incoming
        ? provider.hasMoreIncoming
        : provider.hasMoreOutgoing;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.call_received),
                  label: Text(AppLocalizations.of(context).socialIncoming),
                ),
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.call_made),
                  label: Text(AppLocalizations.of(context).socialOutgoing),
                ),
              ],
              selected: {_incoming},
              onSelectionChanged: (selection) {
                setState(() {
                  _incoming = selection.first;
                });
              },
            ),
          ),
        ),
        if (provider.isMutating) const LinearProgressIndicator(),
        Expanded(
          child: requests.isEmpty
              ? loading
                    ? const Center(child: CircularProgressIndicator())
                    : SocialListState(
                        icon: error == null
                            ? Icons.person_add_outlined
                            : Icons.error_outline,
                        message: error != null
                            ? AppLocalizations.of(context)
                                  .socialRequestsLoadFailed
                            : _incoming
                            ? AppLocalizations.of(context).socialNoIncoming
                            : AppLocalizations.of(context).socialNoOutgoing,
                        onRetry: _refresh,
                      )
              : RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: requests.length + 1,
                    itemBuilder: (context, index) {
                      if (index == requests.length) {
                        return Padding(
                          padding: const EdgeInsets.all(12),
                          child: loading
                              ? const Center(child: CircularProgressIndicator())
                              : error != null
                              ? OutlinedButton(
                                  onPressed: _refresh,
                                  child: Text(
                                    AppLocalizations.of(context).retry,
                                  ),
                                )
                              : hasMore
                              ? OutlinedButton(
                                  onPressed: () {
                                    if (_incoming) {
                                      provider.loadIncoming(append: true);
                                    } else {
                                      provider.loadOutgoing(append: true);
                                    }
                                  },
                                  child: Text(
                                    AppLocalizations.of(context).socialLoadMore,
                                  ),
                                )
                              : const SizedBox.shrink(),
                        );
                      }

                      return _requestCard(provider, requests[index]);
                    },
                  ),
                ),
        ),
      ],
    );
  }
}
