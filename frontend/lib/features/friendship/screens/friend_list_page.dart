import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/friendship_provider.dart';
import '../widgets/social_list_state.dart';
import '../widgets/social_user_tile.dart';
import 'social_user_detail_page.dart';

class FriendListPage extends StatelessWidget {
  const FriendListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FriendshipProvider>();

    final friends = provider.friends;
    final loading = provider.isLoading(FriendshipSection.friends);
    final error = provider.errorFor(FriendshipSection.friends);

    if (friends.isEmpty && loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (friends.isEmpty) {
      return SocialListState(
        icon: error == null ? Icons.people_outline : Icons.error_outline,
        message: error == null
            ? AppLocalizations.of(context).socialNoFriends
            : AppLocalizations.of(context).socialFriendsLoadFailed,
        onRetry: () => provider.loadFriends(),
      );
    }

    final locale = Localizations.localeOf(context).toString();

    return RefreshIndicator(
      onRefresh: () async {
        await provider.loadFriends();
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: friends.length + 1,
        itemBuilder: (context, index) {
          if (index == friends.length) {
            return Padding(
              padding: const EdgeInsets.all(12),
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : error != null
                  ? OutlinedButton(
                      onPressed: () => provider.loadFriends(),
                      child: Text(AppLocalizations.of(context).retry),
                    )
                  : provider.hasMoreFriends
                  ? OutlinedButton(
                      onPressed: () => provider.loadFriends(append: true),
                      child: Text(AppLocalizations.of(context).socialLoadMore),
                    )
                  : const SizedBox.shrink(),
            );
          }

          final friend = friends[index];

          return SocialUserTile(
            key: ValueKey(friend.user.publicId),
            user: friend.user,
            subtitle: Text(
              AppLocalizations.of(context).socialFriendsSince(
                DateFormat.yMMMd(locale)
                    .format(friend.friendsSinceUtc.toLocal()),
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => openSocialUserDetail(context, friend.user),
          );
        },
      ),
    );
  }
}
