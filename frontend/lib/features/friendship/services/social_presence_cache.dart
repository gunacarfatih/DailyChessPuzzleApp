import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/storage/auth_storage.dart';
import '../models/social_target_request.dart';
import '../models/social_user.dart';
import 'friendship_api_service.dart';

class SocialPresenceCache extends ChangeNotifier with WidgetsBindingObserver {
  SocialPresenceCache._() {
    WidgetsBinding.instance.addObserver(this);
  }

  static final instance = SocialPresenceCache._();

  static const _ttl = Duration(seconds: 40);
  static const _refreshInterval = Duration(seconds: 30);

  final _entries = <String, ({bool online, DateTime expires})>{};

  final _watchedUsers = <Object, SocialUser>{};

  int? _generation;
  int _revision = 0;

  Timer? _timer;
  Timer? _scheduledRefresh;

  bool _running = false;
  bool _pending = false;

  bool get _foreground {
    final state = WidgetsBinding.instance.lifecycleState;

    return state == null || state == AppLifecycleState.resumed;
  }

  void _ensureSession() {
    final generation = AuthStorage.instance.sessionGeneration;

    if (_generation != generation) {
      _entries.clear();
      _watchedUsers.clear();
      _generation = generation;
      _revision++;
    }
  }

  bool isOnline(String publicId) {
    _ensureSession();

    final entry = _entries[publicId];

    return entry != null &&
        entry.online &&
        entry.expires.isAfter(DateTime.now());
  }

  void watch(Object owner, SocialUser user) {
    _ensureSession();

    _watchedUsers[owner] = user;

    _timer ??= Timer.periodic(
      _refreshInterval,
      (_) => unawaited(_refreshWatched()),
    );

    _scheduleRefresh();
  }

  void unwatch(Object owner) {
    _watchedUsers.remove(owner);

    if (_watchedUsers.isEmpty) {
      _timer?.cancel();
      _timer = null;

      _scheduledRefresh?.cancel();
      _scheduledRefresh = null;
    }
  }

  void _scheduleRefresh() {
    if (!_foreground || _watchedUsers.isEmpty) return;

    _scheduledRefresh?.cancel();

    _scheduledRefresh = Timer(
      const Duration(milliseconds: 250),
      () => unawaited(_refreshWatched()),
    );
  }

  Future<void> _refreshWatched() async {
    if (!_foreground || _watchedUsers.isEmpty) return;

    await refresh(_watchedUsers.values.toList());
  }

  Future<void> refresh(Iterable<SocialUser> users) async {
    _ensureSession();

    if (!_foreground) return;

    if (_running) {
      _pending = true;
      return;
    }

    _running = true;

    final generation = _generation;
    final revision = _revision;

    bool current() =>
        AuthStorage.instance.sessionGeneration == generation &&
        _revision == revision;

    try {
      final now = DateTime.now();

      _entries.removeWhere((_, entry) => !entry.expires.isAfter(now));

      final unique = {for (final user in users) user.publicId: user};

      final targets = unique.values.where((user) {
        final entry = _entries[user.publicId];

        return entry == null ||
            entry.expires.difference(now) <= const Duration(seconds: 15);
      }).toList();

      if (targets.isEmpty) return;

      final api = FriendshipApiService();

      for (var offset = 0; offset < targets.length; offset += 50) {
        if (!current() || !_foreground) return;

        final batch = targets.skip(offset).take(50).toList();

        try {
          final results = await api.getPresenceBatch(
            targets: batch.map(SocialTargetRequest.fromUser).toList(),
          );

          if (!current()) return;

          final expires = DateTime.now().add(_ttl);

          for (final user in batch) {
            _entries[user.publicId] = (online: false, expires: expires);
          }

          for (final result in results) {
            _entries[result.publicId] = (
              online: result.isOnline,
              expires: expires,
            );
          }

          notifyListeners();
        } catch (_) {
          if (!current()) return;

          for (final user in batch) {
            _entries.remove(user.publicId);
          }

          notifyListeners();
          return;
        }
      }
    } finally {
      _running = false;

      if (_pending) {
        _pending = false;
        _scheduleRefresh();
      }
    }
  }

  void invalidate() {
    _ensureSession();
    _revision++;
    _entries.clear();

    notifyListeners();
    _scheduleRefresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      invalidate();
    }
  }
}
