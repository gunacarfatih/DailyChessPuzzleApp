import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

import 'package:provider/provider.dart';

import '../models/social_enums.dart';
import '../models/social_privacy.dart';
import '../providers/friendship_provider.dart';
import '../widgets/social_list_state.dart';

class SocialPrivacyPage extends StatefulWidget {
  const SocialPrivacyPage({super.key});

  @override
  State<SocialPrivacyPage> createState() => _SocialPrivacyPageState();
}

class _SocialPrivacyPageState extends State<SocialPrivacyPage> {
  SocialPrivacy? _draft;
  bool _loading = true;
  bool _saving = false;
  bool _dirty = false;

  static const _all = [
    SocialAudience.everyone,
    SocialAudience.friendsOnly,
    SocialAudience.nobody,
  ];

  static const _friendRequests = [
    SocialAudience.everyone,
    SocialAudience.nobody,
  ];

  static const _battleInvites = [
    SocialAudience.friendsOnly,
    SocialAudience.nobody,
  ];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    final provider = context.read<FriendshipProvider>();

    setState(() => _loading = true);

    final success = await provider.loadPrivacy();

    if (!mounted) return;

    setState(() {
      _draft = success ? provider.privacy : null;
      _loading = false;
      _dirty = false;
    });
  }

  String _label(SocialAudience audience) {
    return switch (audience) {
      SocialAudience.everyone => AppLocalizations.of(context).socialEveryone,
      SocialAudience.friendsOnly => AppLocalizations.of(
        context,
      ).socialFriendsOnly,
      SocialAudience.nobody => AppLocalizations.of(context).socialNobody,
    };
  }

  void _change(SocialPrivacy value) {
    setState(() {
      _draft = value;
      _dirty = true;
    });
  }

  Future<void> _save() async {
    final draft = _draft;

    if (draft == null || _saving || _loading || !_dirty) return;

    final provider = context.read<FriendshipProvider>();

    setState(() => _saving = true);

    final success = await provider.updatePrivacy(draft);

    if (!mounted) return;

    setState(() {
      _saving = false;

      if (success) {
        _draft = provider.privacy;
        _dirty = false;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? AppLocalizations.of(context).socialPrivacySaved
              : AppLocalizations.of(context).socialPrivacySaveFailed,
        ),
      ),
    );
  }

  Widget _setting({
    required String title,
    required SocialAudience value,
    required List<SocialAudience> allowed,
    required ValueChanged<SocialAudience> onChanged,
    required bool enabled,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: title,
          border: const OutlineInputBorder(),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<SocialAudience>(
            isExpanded: true,
            value: allowed.contains(value) ? value : null,
            items: allowed.map((audience) {
              return DropdownMenuItem(
                value: audience,
                child: Text(_label(audience)),
              );
            }).toList(),
            onChanged: enabled
                ? (next) {
                    if (next != null) onChanged(next);
                  }
                : null,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FriendshipProvider>();
    final draft = _dirty || _saving ? _draft : provider.privacy ?? _draft;

    final enabled =
        !_saving &&
        !_loading &&
        !provider.isMutating &&
        !provider.isLoading(FriendshipSection.privacy);

    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).socialPrivacy)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : draft == null
          ? SocialListState(
              message: AppLocalizations.of(context).socialPrivacyLoadFailed,
              icon: Icons.error_outline,
              onRetry: _load,
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(AppLocalizations.of(context).socialPrivacyDescription),
                const SizedBox(height: 24),
                _setting(
                  title: AppLocalizations.of(context).socialFriendRequests,
                  value: draft.friendRequests,
                  allowed: _friendRequests,
                  enabled: enabled,
                  onChanged: (value) =>
                      _change(draft.copyWith(friendRequests: value)),
                ),
                _setting(
                  title: AppLocalizations.of(context).socialMessages,
                  value: draft.messages,
                  allowed: _all,
                  enabled: enabled,
                  onChanged: (value) =>
                      _change(draft.copyWith(messages: value)),
                ),
                _setting(
                  title: AppLocalizations.of(context).socialBattleInvitations,
                  value: draft.battleInvites,
                  allowed: _battleInvites,
                  enabled: enabled,
                  onChanged: (value) =>
                      _change(draft.copyWith(battleInvites: value)),
                ),
                _setting(
                  title: AppLocalizations.of(context).socialOnlineStatus,
                  value: draft.onlineStatus,
                  allowed: _all,
                  enabled: enabled,
                  onChanged: (value) =>
                      _change(draft.copyWith(onlineStatus: value)),
                ),
                _setting(
                  title: AppLocalizations.of(context).socialLastSeen,
                  value: draft.lastSeen,
                  allowed: _all,
                  enabled: enabled,
                  onChanged: (value) =>
                      _change(draft.copyWith(lastSeen: value)),
                ),
                if (_saving) const LinearProgressIndicator(),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: enabled && _dirty ? _save : null,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(AppLocalizations.of(context).socialSaveChanges),
                ),
                OutlinedButton(
                  onPressed: enabled && _dirty
                      ? () {
                          setState(() {
                            _draft = provider.privacy;
                            _dirty = false;
                          });
                        }
                      : null,
                  child: Text(
                    AppLocalizations.of(context).socialDiscardChanges,
                  ),
                ),
              ],
            ),
    );
  }
}
