import '../models/social_enums.dart';
import '../models/social_notification.dart';
import '../../../core/services/social_signalr_service.dart';

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/models/api_failure.dart';
import '../../../core/models/api_response.dart';
import '../../../core/storage/auth_storage.dart';

import '../models/blocked_user.dart';
import '../models/friend_leaderboard.dart';
import '../models/friend_list_item.dart';
import '../models/friend_request_item.dart';
import '../models/social_page.dart';
import '../models/social_presence.dart';
import '../models/social_privacy.dart';
import '../models/social_relationship.dart';
import '../models/social_target_request.dart';
import '../models/social_user.dart';
import '../models/user_report.dart';

import '../services/friendship_api_service.dart';

enum FriendshipSection {
  friends,
  incoming,
  outgoing,
  search,
  blocked,
  privacy,
  leaderboard,
}

class FriendshipProvider extends ChangeNotifier {
  StreamSubscription<SocialNotification>? _socialSubscription;
  StreamSubscription<void>? _socialRestoreSubscription;

  Timer? _socialRefreshTimer;

  bool _socialRefreshRunning = false;
  bool _socialRefreshPending = false;
  bool _socialPrivacyPending = false;

  void _bindSocialNotifications() {
    if (!_usable || _socialSubscription != null) return;

    final service = SocialSignalRService.instance;

    _socialSubscription = service.notifications.listen((event) {
      if (!_usable) return;

      switch (event.type) {
        case SocialNotificationType.friendRequestsChanged:
        case SocialNotificationType.friendsChanged:
        case SocialNotificationType.blockListChanged:
        case SocialNotificationType.presenceChanged:
          _scheduleSocialRefresh();
          break;

        case SocialNotificationType.privacyChanged:
          _scheduleSocialRefresh(refreshPrivacy: true);
          break;

        case SocialNotificationType.messagesChanged:
        case SocialNotificationType.battleInvitesChanged:
          // These notifications belong to their own feature providers.
          break;
      }
    });

    _socialRestoreSubscription = service.connectionRestored.listen((_) {
      _scheduleSocialRefresh(refreshPrivacy: true);
    });
  }

  void _scheduleSocialRefresh({bool refreshPrivacy = false}) {
    if (!_usable) return;

    _socialRefreshPending = true;

    if (refreshPrivacy) {
      _socialPrivacyPending = true;
    }

    if (_socialRefreshTimer != null || _socialRefreshRunning) {
      return;
    }

    _socialRefreshTimer = Timer(const Duration(milliseconds: 500), () {
      _socialRefreshTimer = null;
      unawaited(_performSocialRefresh());
    });
  }

  Future<void> _performSocialRefresh() async {
    if (!_usable || _socialRefreshRunning) return;

    if (isMutating) {
      _scheduleSocialRefresh();
      return;
    }

    _socialRefreshRunning = true;

    final refreshPrivacy = _socialPrivacyPending;

    _socialRefreshPending = false;
    _socialPrivacyPending = false;

    try {
      final ranking = leaderboard;
      final rankingRevision = _leaderboardRevision;

      final detailUsers = <String, SocialUser>{
        ..._detailUsers,
        for (final item in friends) item.user.publicId: item.user,
        for (final user in searchResults) user.publicId: user,
        for (final item in incomingRequests) item.user.publicId: item.user,
        for (final item in outgoingRequests) item.user.publicId: item.user,
      };

      final relationshipIds = {
        ..._relationships.keys,
        for (final key in _detailRequests.keys)
          if (key.startsWith('relationship:'))
            key.substring('relationship:'.length),
      }.toList();

      final presenceIds = {
        ..._presence.keys,
        for (final key in _detailRequests.keys)
          if (key.startsWith('presence:')) key.substring('presence:'.length),
      }.toList();

      invalidateDetails();

      await refreshLoadedLists();

      if (!_usable) return;

      await Future.wait([
        if (refreshPrivacy &&
            (privacy != null || isLoading(FriendshipSection.privacy)))
          loadPrivacy(),

        if (ranking != null &&
            rankingRevision == _leaderboardRevision &&
            !isLoading(FriendshipSection.leaderboard))
          loadLeaderboard(
            mode: ranking.mode,
            period: ranking.period,
            durationSeconds: ranking.durationSeconds,
          ),

        for (final id in relationshipIds)
          if (detailUsers.containsKey(id)) loadRelationship(detailUsers[id]!),

        for (final id in presenceIds)
          if (detailUsers.containsKey(id)) loadPresence(detailUsers[id]!),
      ]);
    } catch (_) {
      // Individual API failures are managed by the provider.
    } finally {
      _socialRefreshRunning = false;

      if (_usable && _socialRefreshPending) {
        _scheduleSocialRefresh();
      }
    }
  }

  FriendshipProvider({FriendshipApiService? api})
    : _api = api ?? FriendshipApiService(),
      _generation = AuthStorage.instance.sessionGeneration;

  final FriendshipApiService _api;
  final int _generation;

  bool _disposed = false;

  static const int pageSize = 20;

  final Map<FriendshipSection, CancelToken> _requests = {};
  final Map<FriendshipSection, ApiFailure> _errors = {};

  final Map<String, CancelToken> _mutations = {};
  final Map<String, ApiFailure> _mutationErrors = {};

  final Map<String, SocialRelationship> _relationships = {};
  final Map<String, SocialPresence> _presence = {};
  final Map<String, CancelToken> _detailRequests = {};
  final Map<String, SocialUser> _detailUsers = {};
  int _leaderboardRevision = 0;

  int _detailRevision = 0;

  SocialPage<FriendListItem>? _friends;
  SocialPage<FriendRequestItem>? _incoming;
  SocialPage<FriendRequestItem>? _outgoing;
  SocialPage<SocialUser>? _search;
  SocialPage<BlockedUser>? _blocked;

  SocialPrivacy? _privacy;
  FriendLeaderboard? _leaderboard;

  String _searchQuery = '';

  // ==========================================
  // PUBLIC STATE
  // ==========================================

  bool get _usable =>
      !_disposed && AuthStorage.instance.isCurrentGeneration(_generation);

  List<FriendListItem> get friends =>
      _usable ? _friends?.items ?? const [] : const [];

  List<FriendRequestItem> get incomingRequests =>
      _usable ? _incoming?.items ?? const [] : const [];

  List<FriendRequestItem> get outgoingRequests =>
      _usable ? _outgoing?.items ?? const [] : const [];

  List<SocialUser> get searchResults =>
      _usable ? _search?.items ?? const [] : const [];

  List<BlockedUser> get blockedUsers =>
      _usable ? _blocked?.items ?? const [] : const [];

  SocialPrivacy? get privacy => _usable ? _privacy : null;

  FriendLeaderboard? get leaderboard => _usable ? _leaderboard : null;

  String get searchQuery => _usable ? _searchQuery : '';

  bool get hasMoreFriends => _usable && (_friends?.hasNextPage ?? false);

  bool get hasMoreIncoming => _usable && (_incoming?.hasNextPage ?? false);

  bool get hasMoreOutgoing => _usable && (_outgoing?.hasNextPage ?? false);

  bool get hasMoreSearch => _usable && (_search?.hasNextPage ?? false);

  bool get hasMoreBlocked => _usable && (_blocked?.hasNextPage ?? false);

  bool get isMutating => _usable && _mutations.isNotEmpty;

  bool isLoading(FriendshipSection section) =>
      _usable && _requests.containsKey(section);

  ApiFailure? errorFor(FriendshipSection section) =>
      _usable ? _errors[section] : null;

  ApiFailure? mutationError(String key) =>
      _usable ? _mutationErrors[key] : null;

  bool isMutationPending(String key) => _usable && _mutations.containsKey(key);

  SocialRelationship? relationshipFor(String publicId) =>
      _usable ? _relationships[publicId] : null;

  SocialPresence? presenceFor(String publicId) =>
      _usable ? _presence[publicId] : null;

  void _notify() {
    if (_usable) {
      notifyListeners();
    }
  }

  T _unwrap<T>(ApiResponse<T> response) {
    final data = response.data;

    if (!response.success || data == null) {
      throw ApiFailure.fromResponse(response);
    }

    return data;
  }

  // ==========================================
  // REQUEST MANAGEMENT
  // ==========================================

  Future<bool> _load<T>(
    FriendshipSection section,
    Future<ApiResponse<T>> Function(CancelToken) request,
    void Function(T) apply,
  ) async {
    if (!_usable) return false;

    _requests.remove(section)?.cancel();

    final token = CancelToken();

    _requests[section] = token;
    _errors.remove(section);

    _notify();

    try {
      final response = await request(token);

      if (!_usable || !identical(_requests[section], token)) {
        return false;
      }

      apply(_unwrap(response));

      return true;
    } catch (error) {
      if (_usable && identical(_requests[section], token)) {
        final failure = error is ApiFailure
            ? error
            : ApiFailure.fromException(error);

        if (!failure.shouldSuppressNotification && !failure.isCancelled) {
          _errors[section] = failure;
        }
      }

      return false;
    } finally {
      if (identical(_requests[section], token)) {
        _requests.remove(section);
        _notify();
      }
    }
  }

  SocialPage<T> _merge<T>(
    SocialPage<T>? previous,
    SocialPage<T> next,
    String Function(T) keyOf,
  ) {
    final items = <String, T>{};

    for (final item in previous?.items ?? <T>[]) {
      items[keyOf(item)] = item;
    }

    for (final item in next.items) {
      items[keyOf(item)] = item;
    }

    return SocialPage<T>(
      page: next.page,
      pageSize: next.pageSize,
      hasNextPage: next.hasNextPage,
      items: items.values.toList(),
    );
  }

  // ==========================================
  // FRIEND LIST
  // ==========================================

  Future<bool> loadFriends({bool append = false}) {
    if (!_usable) return Future.value(false);

    if (append && (!hasMoreFriends || isLoading(FriendshipSection.friends))) {
      return Future.value(false);
    }

    final previous = append ? _friends : null;
    final page = (previous?.page ?? 0) + 1;

    return _load(
      FriendshipSection.friends,
      (token) =>
          _api.getFriends(page: page, pageSize: pageSize, cancelToken: token),
      (data) {
        _friends = _merge(previous, data, (item) => item.user.publicId);
      },
    );
  }

  // ==========================================
  // INCOMING REQUESTS
  // ==========================================

  Future<bool> loadIncoming({bool append = false}) {
    if (!_usable) return Future.value(false);

    if (append && (!hasMoreIncoming || isLoading(FriendshipSection.incoming))) {
      return Future.value(false);
    }

    final previous = append ? _incoming : null;
    final page = (previous?.page ?? 0) + 1;

    return _load(
      FriendshipSection.incoming,
      (token) => _api.getIncomingRequests(
        page: page,
        pageSize: pageSize,
        cancelToken: token,
      ),
      (data) {
        _incoming = _merge(previous, data, (item) => item.requestId);
      },
    );
  }

  // ==========================================
  // OUTGOING REQUESTS
  // ==========================================

  Future<bool> loadOutgoing({bool append = false}) {
    if (!_usable) return Future.value(false);

    if (append && (!hasMoreOutgoing || isLoading(FriendshipSection.outgoing))) {
      return Future.value(false);
    }

    final previous = append ? _outgoing : null;
    final page = (previous?.page ?? 0) + 1;

    return _load(
      FriendshipSection.outgoing,
      (token) => _api.getOutgoingRequests(
        page: page,
        pageSize: pageSize,
        cancelToken: token,
      ),
      (data) {
        _outgoing = _merge(previous, data, (item) => item.requestId);
      },
    );
  }

  // ==========================================
  // USER SEARCH
  // ==========================================

  void clearSearch() {
    if (!_usable) return;

    _requests.remove(FriendshipSection.search)?.cancel();
    _errors.remove(FriendshipSection.search);

    _searchQuery = '';
    _search = null;

    _notify();
  }

  Future<bool> searchUsers(String query, {bool append = false}) {
    if (!_usable) return Future.value(false);

    final normalized = query.trim();

    if (normalized.length < 3) {
      clearSearch();
      return Future.value(true);
    }

    if (append &&
        (normalized != _searchQuery ||
            !hasMoreSearch ||
            isLoading(FriendshipSection.search))) {
      return Future.value(false);
    }

    if (!append) {
      _search = null;
    }

    _searchQuery = normalized;

    final previous = append ? _search : null;
    final page = (previous?.page ?? 0) + 1;

    return _load(
      FriendshipSection.search,
      (token) => _api.searchUsers(
        query: normalized,
        page: page,
        pageSize: pageSize,
        cancelToken: token,
      ),
      (data) {
        _search = _merge(previous, data, (item) => item.publicId);
      },
    );
  }

  // ==========================================
  // BLOCKED USERS
  // ==========================================

  Future<bool> loadBlocked({bool append = false}) {
    if (!_usable) return Future.value(false);

    if (append && (!hasMoreBlocked || isLoading(FriendshipSection.blocked))) {
      return Future.value(false);
    }

    final previous = append ? _blocked : null;
    final page = (previous?.page ?? 0) + 1;

    return _load(
      FriendshipSection.blocked,
      (token) => _api.getBlockedUsers(
        page: page,
        pageSize: pageSize,
        cancelToken: token,
      ),
      (data) {
        _blocked = _merge(previous, data, (item) => item.user.publicId);
      },
    );
  }

  // ==========================================
  // PRIVACY AND LEADERBOARD
  // ==========================================

  Future<bool> loadPrivacy() {
    return _load(
      FriendshipSection.privacy,
      (token) => _api.getPrivacy(cancelToken: token),
      (data) => _privacy = data,
    );
  }

  Future<bool> loadLeaderboard({
    String mode = 'daily',
    String period = 'daily',
    int? durationSeconds,
  }) {
    _leaderboardRevision++;

    return _load(
      FriendshipSection.leaderboard,
      (token) => _api.getLeaderboard(
        mode: mode,
        period: period,
        durationSeconds: durationSeconds,
        cancelToken: token,
      ),
      (data) => _leaderboard = data,
    );
  }

  // ==========================================
  // USER DETAILS
  // ==========================================

  Future<T?> _loadDetail<T>(
    String key,
    Future<ApiResponse<T>> Function(CancelToken) request,
    void Function(T) apply,
  ) async {
    if (!_usable) return null;

    _detailRequests.remove(key)?.cancel();

    final token = CancelToken();
    final revision = _detailRevision;

    _detailRequests[key] = token;

    try {
      final response = await request(token);

      if (!_usable ||
          revision != _detailRevision ||
          !identical(_detailRequests[key], token)) {
        return null;
      }

      final data = _unwrap(response);

      apply(data);
      _notify();

      return data;
    } catch (_) {
      return null;
    } finally {
      if (identical(_detailRequests[key], token)) {
        _detailRequests.remove(key);
      }
    }
  }

  Future<SocialRelationship?> loadRelationship(SocialUser user) {
    if (!_usable) return Future.value(null);

    _detailUsers[user.publicId] = user;
    _relationships.remove(user.publicId);
    _notify();

    return _loadDetail(
      'relationship:${user.publicId}',
      (token) => _api.getRelationship(
        target: SocialTargetRequest.fromUser(user),
        cancelToken: token,
      ),
      (data) => _relationships[user.publicId] = data,
    );
  }

  Future<SocialPresence?> loadPresence(SocialUser user) {
    if (!_usable) return Future.value(null);

    _detailUsers[user.publicId] = user;
    _presence.remove(user.publicId);
    _notify();

    return _loadDetail(
      'presence:${user.publicId}',
      (token) => _api.getPresence(
        target: SocialTargetRequest.fromUser(user),
        cancelToken: token,
      ),
      (data) => _presence[user.publicId] = data,
    );
  }

  void invalidateDetails() {
    if (!_usable) return;

    _detailRevision++;

    for (final token in _detailRequests.values) {
      token.cancel();
    }

    _detailRequests.clear();
    _relationships.clear();
    _presence.clear();

    _notify();
  }

  // ==========================================
  // MUTATION MANAGEMENT
  // ==========================================

  Future<bool> _mutate<T>(
    String key,
    Future<ApiResponse<T>> Function(CancelToken) request, {
    void Function(T)? apply,
    bool refreshSocial = true,
  }) async {
    if (!_usable || _mutations.isNotEmpty) {
      return false;
    }

    final token = CancelToken();

    _mutations[key] = token;
    _mutationErrors.remove(key);

    _notify();

    try {
      final response = await request(token);

      if (!_usable) return false;

      final data = _unwrap(response);

      apply?.call(data);

      if (refreshSocial) {
        invalidateDetails();
        await refreshLoadedLists();
      }

      return _usable;
    } catch (error) {
      if (_usable) {
        final failure = error is ApiFailure
            ? error
            : ApiFailure.fromException(error);

        if (!failure.shouldSuppressNotification && !failure.isCancelled) {
          _mutationErrors[key] = failure;
        }
      }

      return false;
    } finally {
      if (identical(_mutations[key], token)) {
        _mutations.remove(key);
        _notify();
      }
    }
  }

  // ==========================================
  // FRIENDSHIP COMMANDS
  // ==========================================

  Future<bool> sendFriendRequest(SocialUser user) {
    return _mutate(
      'send:${user.publicId}',
      (token) => _api.sendFriendRequest(
        target: SocialTargetRequest.fromUser(user),
        cancelToken: token,
      ),
    );
  }

  Future<bool> acceptRequest(String requestId) {
    return _mutate(
      'accept:$requestId',
      (token) => _api.acceptRequest(requestId: requestId, cancelToken: token),
    );
  }

  Future<bool> rejectRequest(String requestId) {
    return _mutate(
      'reject:$requestId',
      (token) => _api.rejectRequest(requestId: requestId, cancelToken: token),
    );
  }

  Future<bool> cancelRequest(String requestId) {
    return _mutate(
      'cancel:$requestId',
      (token) => _api.cancelRequest(requestId: requestId, cancelToken: token),
    );
  }

  Future<bool> removeFriend(SocialUser user) {
    return _mutate(
      'remove:${user.publicId}',
      (token) => _api.removeFriend(
        target: SocialTargetRequest.fromUser(user),
        cancelToken: token,
      ),
      apply: (data) {
        if (!data.completed) {
          throw const FormatException('Friend removal not completed.');
        }
      },
    );
  }

  Future<bool> blockUser(SocialUser user) {
    return _mutate(
      'block:${user.publicId}',
      (token) => _api.blockUser(
        target: SocialTargetRequest.fromUser(user),
        cancelToken: token,
      ),
      apply: (data) {
        if (!data.completed) {
          throw const FormatException('Block operation not completed.');
        }
      },
    );
  }

  Future<bool> unblockUser(SocialUser user) {
    return _mutate(
      'unblock:${user.publicId}',
      (token) => _api.unblockUser(
        target: SocialTargetRequest.fromUser(user),
        cancelToken: token,
      ),
      apply: (data) {
        if (!data.completed) {
          throw const FormatException('Unblock operation not completed.');
        }
      },
    );
  }

  Future<bool> updatePrivacy(SocialPrivacy privacy) {
    return _mutate(
      'privacy',
      (token) => _api.updatePrivacy(privacy: privacy, cancelToken: token),
      apply: (data) {
        _requests.remove(FriendshipSection.privacy)?.cancel();
        _privacy = data;
      },
      refreshSocial: false,
    );
  }

  Future<bool> reportUser(UserReportRequest request) {
    return _mutate(
      'report:${request.target.publicId}',
      (token) => _api.reportUser(request: request, cancelToken: token),
      refreshSocial: false,
    );
  }

  // ==========================================
  // REFRESH
  // ==========================================

  Future<void> initialize() async {
    _bindSocialNotifications();
    if (!_usable) return;

    await Future.wait([loadFriends(), loadIncoming(), loadOutgoing()]);
  }

  Future<void> refreshLoadedLists() async {
    if (!_usable) return;

    final query = _searchQuery;

    await Future.wait([
      loadFriends(),
      loadIncoming(),
      loadOutgoing(),
      if (_blocked != null || isLoading(FriendshipSection.blocked))
        loadBlocked(),
      if (query.isNotEmpty) searchUsers(query),
    ]);
  }

  // ==========================================
  // DISPOSE
  // ==========================================

  @override
  void dispose() {
    _disposed = true;

    _socialRefreshTimer?.cancel();
    _socialRefreshTimer = null;

    final notificationSubscription = _socialSubscription;
    final restoreSubscription = _socialRestoreSubscription;

    if (notificationSubscription != null) {
      unawaited(notificationSubscription.cancel());
    }

    if (restoreSubscription != null) {
      unawaited(restoreSubscription.cancel());
    }

    _socialSubscription = null;
    _socialRestoreSubscription = null;

    for (final token in _requests.values) {
      token.cancel();
    }

    for (final token in _mutations.values) {
      token.cancel();
    }

    for (final token in _detailRequests.values) {
      token.cancel();
    }

    _requests.clear();
    _mutations.clear();
    _detailRequests.clear();

    _errors.clear();
    _mutationErrors.clear();
    _detailUsers.clear();
    _relationships.clear();
    _presence.clear();

    _friends = null;
    _incoming = null;
    _outgoing = null;
    _search = null;
    _blocked = null;
    _privacy = null;
    _leaderboard = null;

    super.dispose();
  }
}
