import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/social_user.dart';
import '../providers/friendship_provider.dart';
import '../widgets/social_user_tile.dart';
import '../widgets/social_list_state.dart';

class BlockedUsersPage extends StatefulWidget {
  const BlockedUsersPage({super.key});

  @override
  State<BlockedUsersPage> createState() => _BlockedUsersPageState();
}

class _BlockedUsersPageState extends State<BlockedUsersPage> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<FriendshipProvider>().loadBlocked();
      }
    });
  }

  Future<void> _refresh() async {
    await context.read<FriendshipProvider>().loadBlocked();
  }

  Future<void> _unblock(SocialUser user) async {
    final provider = context.read<FriendshipProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context).socialUnblockQuestion),
        content: Text(user.username),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppLocalizations.of(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(AppLocalizations.of(context).socialUnblock),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    final success = await provider.unblockUser(user);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? AppLocalizations.of(context).socialUnblocked
              : AppLocalizations.of(context).socialUnblockFailed,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FriendshipProvider>();
    final users = provider.blockedUsers;
    final loading = provider.isLoading(FriendshipSection.blocked);
    final error = provider.errorFor(FriendshipSection.blocked);

    final locale = Localizations.localeOf(context).toString();

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context).socialBlockedUsers),
        actions: [
          IconButton(
            tooltip: AppLocalizations.of(context).socialRefresh,
            onPressed: loading ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: users.isEmpty
          ? loading
                ? const Center(child: CircularProgressIndicator())
                : SocialListState(
                    message: error == null
                        ? AppLocalizations.of(context).socialNoBlockedUsers
                        : AppLocalizations.of(context).socialBlockedLoadFailed,
                    icon: error == null ? Icons.block : Icons.error_outline,
                    onRetry: _refresh,
                  )
          : RefreshIndicator(
              onRefresh: _refresh,
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: users.length + 1,
                itemBuilder: (context, index) {
                  if (index == users.length) {
                    return Padding(
                      padding: const EdgeInsets.all(12),
                      child: loading
                          ? const Center(child: CircularProgressIndicator())
                          : error != null
                          ? OutlinedButton(
                              onPressed: _refresh,
                              child: Text(AppLocalizations.of(context).retry),
                            )
                          : provider.hasMoreBlocked
                          ? OutlinedButton(
                              onPressed: () =>
                                  provider.loadBlocked(append: true),
                              child: Text(
                                AppLocalizations.of(context).socialLoadMore,
                              ),
                            )
                          : const SizedBox.shrink(),
                    );
                  }

                  final item = users[index];

                  return SocialUserTile(
                    key: ValueKey(item.user.publicId),
                    user: item.user,
                    subtitle: Text(
                      AppLocalizations.of(context).socialBlockedOn(
                        DateFormat.yMMMd(locale)
                            .format(item.blockedAtUtc.toLocal()),
                      ),
                    ),
                    trailing: IconButton(
                      tooltip: AppLocalizations.of(context).socialUnblock,
                      onPressed: provider.isMutating
                          ? null
                          : () => _unblock(item.user),
                      icon: const Icon(Icons.lock_open_outlined),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
