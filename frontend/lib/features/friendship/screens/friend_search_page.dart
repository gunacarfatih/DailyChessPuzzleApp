import 'dart:async';

import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

import 'package:provider/provider.dart';

import '../providers/friendship_provider.dart';
import '../widgets/social_list_state.dart';
import '../widgets/social_user_tile.dart';
import 'social_user_detail_page.dart';

class FriendSearchPage extends StatefulWidget {
  const FriendSearchPage({super.key});

  @override
  State<FriendSearchPage> createState() => _FriendSearchPageState();
}

class _FriendSearchPageState extends State<FriendSearchPage>
    with AutomaticKeepAliveClientMixin {
  final _controller = TextEditingController();

  Timer? _debounce;
  bool _waiting = false;

  @override
  bool get wantKeepAlive => true;

  void _onChanged(String value) {
    _debounce?.cancel();

    final provider = context.read<FriendshipProvider>();
    final query = value.trim();

    provider.clearSearch();

    setState(() {
      _waiting = query.length >= 3;
    });

    if (query.length < 3) return;

    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;

      setState(() => _waiting = false);

      provider.searchUsers(query);
    });
  }

  void _submit() {
    _debounce?.cancel();

    setState(() => _waiting = false);

    context.read<FriendshipProvider>().searchUsers(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final provider = context.watch<FriendshipProvider>();

    final loading = provider.isLoading(FriendshipSection.search);

    final error = provider.errorFor(FriendshipSection.search);

    final results = provider.searchResults;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _controller,
            textInputAction: TextInputAction.search,
            autocorrect: false,
            maxLength: 64,
            onChanged: _onChanged,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context).socialSearchUsername,
              prefixIcon: const Icon(Icons.search),
              counterText: '',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: AppLocalizations.of(context).socialClearSearch,
                icon: const Icon(Icons.close),
                onPressed: () {
                  _controller.clear();
                  _onChanged('');
                },
              ),
            ),
          ),
        ),
        Expanded(
          child: _waiting || (loading && results.isEmpty)
              ? const Center(child: CircularProgressIndicator())
              : results.isEmpty
              ? SocialListState(
                  icon: error == null
                      ? Icons.person_search_outlined
                      : Icons.error_outline,
                  message: error != null
                      ? AppLocalizations.of(context).socialSearchFailed
                      : _controller.text.trim().length < 3
                      ? AppLocalizations.of(context).socialSearchPrompt
                      : AppLocalizations.of(context).socialNoUsers,
                  onRetry: error == null ? null : _submit,
                )
              : ListView.builder(
                  itemCount: results.length + 1,
                  itemBuilder: (context, index) {
                    if (index == results.length) {
                      return Padding(
                        padding: const EdgeInsets.all(12),
                        child: loading
                            ? const Center(child: CircularProgressIndicator())
                            : error != null
                            ? OutlinedButton(
                                onPressed: _submit,
                                child: Text(AppLocalizations.of(context).retry),
                              )
                            : provider.hasMoreSearch
                            ? OutlinedButton(
                                onPressed: () => provider.searchUsers(
                                  provider.searchQuery,
                                  append: true,
                                ),
                                child: Text(
                                  AppLocalizations.of(context).socialLoadMore,
                                ),
                              )
                            : const SizedBox.shrink(),
                      );
                    }

                    final user = results[index];

                    return SocialUserTile(
                      key: ValueKey(user.publicId),
                      user: user,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => openSocialUserDetail(context, user),
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();

    super.dispose();
  }
}
