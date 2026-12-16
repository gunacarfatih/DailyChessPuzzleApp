import 'package:flutter/material.dart';

import '../models/social_user.dart';
import 'online_presence_avatar.dart';

class SocialUserTile extends StatelessWidget {
  const SocialUserTile({
    super.key,
    required this.user,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final SocialUser user;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final name = user.username.trim();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        leading: OnlinePresenceAvatar(
          user: user,
          child: CircleAvatar(
            child: Text(
              name.isEmpty
                  ? '?'
                  : String.fromCharCode(name.runes.first).toUpperCase(),
            ),
          ),
        ),
        title: Text(
          user.username,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle:
            subtitle ??
            (user.countryCode == null ? null : Text(user.countryCode!)),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }
}
