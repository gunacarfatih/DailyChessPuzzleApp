import '../../battle/widgets/battle_invite_dialog.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../messaging/providers/messaging_provider.dart';
import '../../messaging/screens/chat_page.dart';
import '../models/social_target_request.dart';

import '../../../providers/auth_provider.dart';
import '../../../l10n/generated/app_localizations.dart';

import '../models/social_enums.dart';
import '../models/social_user.dart';
import '../providers/friendship_provider.dart';
import '../widgets/user_report_dialog.dart';

Future<void> openSocialUserDetail(BuildContext context, SocialUser user) {
  final provider = context.read<FriendshipProvider>();
  final generation = context.read<AuthProvider>().sessionGeneration;

  return Navigator.of(context).push<void>(
    MaterialPageRoute(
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
          child: SocialUserDetailPage(user: user),
        );
      },
    ),
  );
}

class SocialUserDetailPage extends StatefulWidget {
  const SocialUserDetailPage({super.key, required this.user});

  final SocialUser user;

  @override
  State<SocialUserDetailPage> createState() => _SocialUserDetailPageState();
}

class _SocialUserDetailPageState extends State<SocialUserDetailPage> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _refresh();
      }
    });
  }

  Future<void> _refresh() async {
    if (!mounted) return;

    final provider = context.read<FriendshipProvider>();

    setState(() => _loading = true);

    await Future.wait([
      provider.loadRelationship(widget.user),
      provider.loadPresence(widget.user),
    ]);

    if (mounted) {
      setState(() => _loading = false);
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

    await _refresh();
  }

  Future<void> _blockUser() async {
    final provider = context.read<FriendshipProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context).socialBlockQuestion),
        content: Text(
          AppLocalizations.of(dialogContext)
              .socialBlockDescription(widget.user.username),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppLocalizations.of(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(AppLocalizations.of(context).socialBlock),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    await _perform(() => provider.blockUser(widget.user));
  }

  Future<void> _openMessaging() async {
    final auth = context.read<AuthProvider>();
    final provider = context.read<MessagingProvider?>();

    if (!auth.isLoggedIn || provider == null || provider.isMutating) {
      return;
    }

    final generation = auth.sessionGeneration;

    final conversation = await provider.openConversation(
      SocialTargetRequest.fromUser(widget.user),
    );

    if (!mounted ||
        context.read<AuthProvider>().sessionGeneration != generation) {
      return;
    }

    if (conversation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).socialOperationFailed),
        ),
      );
      return;
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (routeContext) {
          final currentAuth = routeContext.watch<AuthProvider>();

          if (!currentAuth.isLoggedIn ||
              currentAuth.sessionGeneration != generation) {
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

          return ChangeNotifierProvider<MessagingProvider>.value(
            value: provider,
            child: ChatPage(
              conversationId: conversation.conversationId,
              username: widget.user.username,
            ),
          );
        },
      ),
    );

    if (mounted &&
        context.read<AuthProvider>().sessionGeneration == generation) {
      await provider.refreshInbox();
    }
  }

  Future<void> _reportUser() async {
    final success = await openUserReportDialog(context, widget.user);

    if (!mounted || success != true) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).socialReportSubmitted),
      ),
    );
  }

  String _relationshipLabel(SocialRelationshipStatus status) {
    return switch (status) {
      SocialRelationshipStatus.none => AppLocalizations.of(
        context,
      ).socialNotFriends,
      SocialRelationshipStatus.friends => AppLocalizations.of(
        context,
      ).socialFriends,
      SocialRelationshipStatus.outgoingRequest => AppLocalizations.of(
        context,
      ).socialRequestSent,
      SocialRelationshipStatus.incomingRequest => AppLocalizations.of(
        context,
      ).socialIncomingRequest,
      SocialRelationshipStatus.blocked => AppLocalizations.of(
        context,
      ).socialBlocked,
      SocialRelationshipStatus.unavailable => AppLocalizations.of(
        context,
      ).socialUnavailable,
    };
  }

  String _presenceLabel(SocialPresenceStatus status) {
    return switch (status) {
      SocialPresenceStatus.offline => AppLocalizations.of(
        context,
      ).socialOffline,
      SocialPresenceStatus.online => AppLocalizations.of(context).socialOnline,
      SocialPresenceStatus.inGame => AppLocalizations.of(context).socialInGame,
      SocialPresenceStatus.hidden => AppLocalizations.of(
        context,
      ).socialStatusUnavailable,
    };
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FriendshipProvider>();
    final user = widget.user;

    final relationship = provider.relationshipFor(user.publicId);

    final presence = provider.presenceFor(user.publicId);

    final busy = provider.isMutating || _loading;

    return Scaffold(
      appBar: AppBar(
        title: Text(user.username),
        actions: [
          IconButton(
            tooltip: AppLocalizations.of(context).socialRefresh,
            onPressed: busy ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const CircleAvatar(radius: 40, child: Icon(Icons.person, size: 40)),
          const SizedBox(height: 16),
          Text(
            user.username,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (user.countryCode != null)
            Text(user.countryCode!, textAlign: TextAlign.center),
          if (presence != null)
            Text(_presenceLabel(presence.status), textAlign: TextAlign.center),
          const SizedBox(height: 24),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (relationship == null)
            OutlinedButton(
              onPressed: _refresh,
              child: Text(AppLocalizations.of(context).retry),
            )
          else ...[
            Text(
              _relationshipLabel(relationship.status),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (relationship.isFriend && relationship.canSendBattleInvite)
              FilledButton.icon(
                onPressed: busy
                    ? null
                    : () => showBattleInviteDialog(context, user),
                icon: const Icon(Icons.emoji_events_outlined),
                label: const Text('Battle daveti gönder'),
              ),
            if (relationship.isFriend || relationship.canSendMessageRequest)
              FilledButton.icon(
                onPressed: busy ? null : _openMessaging,
                icon: const Icon(Icons.chat_bubble_outline),
                label: Text(AppLocalizations.of(context).socialMessages),
              ),
            if (relationship.canSendFriendRequest)
              FilledButton.icon(
                onPressed: busy
                    ? null
                    : () => _perform(() => provider.sendFriendRequest(user)),
                icon: const Icon(Icons.person_add_outlined),
                label: Text(
                  AppLocalizations.of(context).socialSendFriendRequest,
                ),
              ),
            if (relationship.hasOutgoingRequest &&
                relationship.pendingRequestId != null)
              OutlinedButton(
                onPressed: busy
                    ? null
                    : () => _perform(
                        () => provider.cancelRequest(
                          relationship.pendingRequestId!,
                        ),
                      ),
                child: Text(AppLocalizations.of(context).socialCancelRequest),
              ),
            if (relationship.hasIncomingRequest &&
                relationship.pendingRequestId != null) ...[
              FilledButton(
                onPressed: busy
                    ? null
                    : () => _perform(
                        () => provider.acceptRequest(
                          relationship.pendingRequestId!,
                        ),
                      ),
                child: Text(AppLocalizations.of(context).socialAcceptRequest),
              ),
              OutlinedButton(
                onPressed: busy
                    ? null
                    : () => _perform(
                        () => provider.rejectRequest(
                          relationship.pendingRequestId!,
                        ),
                      ),
                child: Text(AppLocalizations.of(context).socialRejectRequest),
              ),
            ],
            if (relationship.isFriend)
              OutlinedButton.icon(
                onPressed: busy
                    ? null
                    : () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: Text(
                              AppLocalizations.of(context)
                                  .socialRemoveFriendQuestion,
                            ),
                            content: Text(user.username),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.pop(dialogContext, false),
                                child: Text(
                                  AppLocalizations.of(context).cancel,
                                ),
                              ),
                              FilledButton(
                                onPressed: () =>
                                    Navigator.pop(dialogContext, true),
                                child: Text(
                                  AppLocalizations.of(context).socialRemove,
                                ),
                              ),
                            ],
                          ),
                        );

                        if (confirmed == true && mounted) {
                          await _perform(() => provider.removeFriend(user));
                        }
                      },
                icon: const Icon(Icons.person_remove_outlined),
                label: Text(AppLocalizations.of(context).socialRemoveFriend),
              ),
            if (relationship.status != SocialRelationshipStatus.blocked &&
                relationship.status != SocialRelationshipStatus.unavailable)
              OutlinedButton.icon(
                onPressed: busy ? null : _blockUser,
                icon: const Icon(Icons.block),
                label: Text(AppLocalizations.of(context).socialBlockUser),
              ),
            if (relationship.status != SocialRelationshipStatus.unavailable)
              OutlinedButton.icon(
                onPressed: busy ? null : _reportUser,
                icon: const Icon(Icons.flag_outlined),
                label: Text(AppLocalizations.of(context).socialReportUser),
              ),
          ],
        ],
      ),
    );
  }
}
