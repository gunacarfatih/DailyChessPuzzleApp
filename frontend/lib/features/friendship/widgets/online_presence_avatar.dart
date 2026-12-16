import 'package:flutter/material.dart';

import '../models/social_user.dart';
import '../services/social_presence_cache.dart';

class OnlinePresenceAvatar extends StatefulWidget {
  const OnlinePresenceAvatar({
    super.key,
    required this.user,
    required this.child,
  });

  final SocialUser? user;
  final Widget child;

  @override
  State<OnlinePresenceAvatar> createState() => _OnlinePresenceAvatarState();
}

class _OnlinePresenceAvatarState extends State<OnlinePresenceAvatar> {
  final _cache = SocialPresenceCache.instance;

  void _register() {
    final user = widget.user;

    if (user != null) {
      _cache.watch(this, user);
    }
  }

  @override
  void initState() {
    super.initState();
    _register();
  }

  @override
  void didUpdateWidget(covariant OnlinePresenceAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.user?.publicId != widget.user?.publicId ||
        oldWidget.user?.username != widget.user?.username) {
      _cache.unwatch(this);
      _register();
    }
  }

  @override
  void dispose() {
    _cache.unwatch(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _cache,
      child: widget.child,
      builder: (context, child) {
        final user = widget.user;

        final online = user != null && _cache.isOnline(user.publicId);

        return Stack(
          clipBehavior: Clip.none,
          children: [
            child!,
            if (online)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    color: const Color(0xFF22C55E),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.surface,
                      width: 2,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
