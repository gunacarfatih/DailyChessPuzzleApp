import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../providers/auth_provider.dart';
import '../providers/friendship_provider.dart';
import 'blocked_users_page.dart';
import 'friend_leaderboard_page.dart';
import 'friend_list_page.dart';
import 'friend_requests_page.dart';
import 'friend_search_page.dart';
import 'social_privacy_page.dart';

class FriendshipPage extends StatelessWidget {
  const FriendshipPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final l10n = AppLocalizations.of(context);

    if (!auth.isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.socialFriends)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.people_outline, size: 64),
                const SizedBox(height: 20),
                Text(l10n.socialSignInRequired, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      );
    }

    return ChangeNotifierProvider(
      key: ValueKey(auth.sessionGeneration),
      create: (_) => FriendshipProvider()..initialize(),
      child: const _FriendshipView(),
    );
  }
}

class _FriendshipView extends StatelessWidget {
  const _FriendshipView();

  void _openPage(BuildContext context, Widget page) {
    final provider = context.read<FriendshipProvider>();
    final generation = context.read<AuthProvider>().sessionGeneration;

    Navigator.of(context).push<void>(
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

          return ChangeNotifierProvider.value(value: provider, child: page);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<FriendshipProvider>();

    final incomingCount = provider.incomingRequests
        .where((request) => request.status.isPending)
        .length;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.socialFriends),
          actions: [
            PopupMenuButton<String>(
              tooltip: l10n.socialSettings,
              onSelected: (value) {
                if (value == 'blocked') {
                  _openPage(context, const BlockedUsersPage());
                } else if (value == 'privacy') {
                  _openPage(context, const SocialPrivacyPage());
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'blocked',
                  child: ListTile(
                    leading: const Icon(Icons.block),
                    title: Text(l10n.socialBlockedUsers),
                  ),
                ),
                PopupMenuItem(
                  value: 'privacy',
                  child: ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: Text(l10n.socialPrivacy),
                  ),
                ),
              ],
            ),
          ],
          bottom: TabBar(
            isScrollable: false,
            tabAlignment: TabAlignment.fill,
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            indicatorSize: TabBarIndicatorSize.tab,
            labelStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            tabs: [
              Tab(
                icon: const Icon(Icons.people_outline),
                child: Text(
                  l10n.socialFriends,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Tab(
                icon: const Icon(Icons.person_search_outlined),
                child: Text(
                  l10n.socialFindFriends,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Tab(
                icon: Badge(
                  isLabelVisible: incomingCount > 0,
                  label: Text(
                    provider.hasMoreIncoming
                        ? '$incomingCount+'
                        : '$incomingCount',
                  ),
                  child: const Icon(Icons.person_add_outlined),
                ),
                child: Text(
                  l10n.socialRequests,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Tab(
                icon: const Icon(Icons.leaderboard_outlined),
                child: Text(
                  l10n.socialRankings,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            FriendListPage(),
            FriendSearchPage(),
            FriendRequestsPage(),
            FriendLeaderboardPage(),
          ],
        ),
      ),
    );
  }
}
