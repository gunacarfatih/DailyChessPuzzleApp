import 'package:dio/dio.dart';

import '../../../core/models/api_response.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/auth_storage.dart';

import '../models/blocked_user.dart';
import '../models/friend_leaderboard.dart';
import '../models/friend_list_item.dart';
import '../models/friend_request_item.dart';
import '../models/friend_request_response.dart';
import '../models/social_completed.dart';
import '../models/social_page.dart';
import '../models/social_presence.dart';
import '../models/social_presence_batch_item.dart';
import '../models/social_privacy.dart';
import '../models/social_relationship.dart';
import '../models/social_target_request.dart';
import '../models/social_user.dart';
import '../models/user_report.dart';

import 'friendship_endpoints.dart';

class FriendshipApiService {
  FriendshipApiService({Dio? dio})
    : _dio = dio ?? ApiClient.dio,
      _generation = AuthStorage.instance.sessionGeneration;

  final Dio _dio;
  final int _generation;

  // ==========================================
  // SESSION SECURITY
  // ==========================================

  Options _sessionOptions(String method) {
    AuthStorage.instance.ensureCurrentGeneration(_generation);

    return Options(
      method: method,
      extra: {ApiClient.sessionGenerationKey: _generation},
    );
  }

  Map<String, dynamic> _asMap(Object? value) {
    if (value is! Map) {
      throw const FormatException('Invalid Friendship response object.');
    }

    return Map<String, dynamic>.from(value);
  }

  ApiResponse<T> _parse<T>(
    Response<dynamic> response,
    T Function(Map<String, dynamic>) parser,
  ) {
    AuthStorage.instance.ensureCurrentGeneration(_generation);

    final json = _asMap(response.data);
    final status = response.statusCode ?? 0;

    json['status'] ??= status;

    final successful = status >= 200 && status < 300 && json['success'] == true;

    if (!successful) {
      json['success'] = false;
      json['data'] = null;
    } else if (json['data'] == null) {
      throw const FormatException('Missing Friendship response data.');
    }

    return ApiResponse<T>.fromJson(
      json,
      fromJsonT: (value) => parser(_asMap(value)),
    );
  }

  Future<ApiResponse<T>> _request<T>(
    String method,
    String path,
    T Function(Map<String, dynamic>) parser, {
    Map<String, dynamic>? query,
    Object? data,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.request<dynamic>(
      path,
      data: data,
      queryParameters: query,
      options: _sessionOptions(method),
      cancelToken: cancelToken,
    );

    return _parse(response, parser);
  }

  Map<String, dynamic> _pagination(int page, int pageSize) {
    if (page < 1 || pageSize < 1) {
      throw ArgumentError('Invalid pagination.');
    }

    return {'page': page, 'pageSize': pageSize};
  }

  // ==========================================
  // USER SEARCH
  // ==========================================

  Future<ApiResponse<SocialPage<SocialUser>>> searchUsers({
    required String query,
    int page = 1,
    int pageSize = 20,
    CancelToken? cancelToken,
  }) {
    return _request(
      'GET',
      FriendshipEndpoints.searchUsers,
      (json) => SocialPage<SocialUser>.fromJson(json, SocialUser.fromJson),
      query: {..._pagination(page, pageSize), 'query': query.trim()},
      cancelToken: cancelToken,
    );
  }

  // ==========================================
  // RELATIONSHIP
  // ==========================================

  Future<ApiResponse<SocialRelationship>> getRelationship({
    required SocialTargetRequest target,
    CancelToken? cancelToken,
  }) {
    return _request(
      'POST',
      FriendshipEndpoints.relationship,
      SocialRelationship.fromJson,
      data: target.toJson(),
      cancelToken: cancelToken,
    );
  }

  // ==========================================
  // FRIEND LIST
  // ==========================================

  Future<ApiResponse<SocialPage<FriendListItem>>> getFriends({
    int page = 1,
    int pageSize = 20,
    CancelToken? cancelToken,
  }) {
    return _request(
      'GET',
      FriendshipEndpoints.friends,
      (json) =>
          SocialPage<FriendListItem>.fromJson(json, FriendListItem.fromJson),
      query: _pagination(page, pageSize),
      cancelToken: cancelToken,
    );
  }

  Future<ApiResponse<SocialCompleted>> removeFriend({
    required SocialTargetRequest target,
    CancelToken? cancelToken,
  }) {
    return _request(
      'POST',
      FriendshipEndpoints.removeFriend,
      SocialCompleted.fromJson,
      data: target.toJson(),
      cancelToken: cancelToken,
    );
  }

  // ==========================================
  // FRIEND REQUESTS
  // ==========================================

  Future<ApiResponse<FriendRequestResponse>> sendFriendRequest({
    required SocialTargetRequest target,
    CancelToken? cancelToken,
  }) {
    return _request(
      'POST',
      FriendshipEndpoints.friendRequests,
      FriendRequestResponse.fromJson,
      data: target.toJson(),
      cancelToken: cancelToken,
    );
  }

  Future<ApiResponse<SocialPage<FriendRequestItem>>> getIncomingRequests({
    int page = 1,
    int pageSize = 20,
    CancelToken? cancelToken,
  }) {
    return _request(
      'GET',
      FriendshipEndpoints.incomingRequests,
      (json) => SocialPage<FriendRequestItem>.fromJson(
        json,
        FriendRequestItem.fromJson,
      ),
      query: _pagination(page, pageSize),
      cancelToken: cancelToken,
    );
  }

  Future<ApiResponse<SocialPage<FriendRequestItem>>> getOutgoingRequests({
    int page = 1,
    int pageSize = 20,
    CancelToken? cancelToken,
  }) {
    return _request(
      'GET',
      FriendshipEndpoints.outgoingRequests,
      (json) => SocialPage<FriendRequestItem>.fromJson(
        json,
        FriendRequestItem.fromJson,
      ),
      query: _pagination(page, pageSize),
      cancelToken: cancelToken,
    );
  }

  Future<ApiResponse<FriendRequestResponse>> acceptRequest({
    required String requestId,
    CancelToken? cancelToken,
  }) {
    return _request(
      'POST',
      FriendshipEndpoints.acceptRequest(requestId),
      FriendRequestResponse.fromJson,
      cancelToken: cancelToken,
    );
  }

  Future<ApiResponse<FriendRequestResponse>> rejectRequest({
    required String requestId,
    CancelToken? cancelToken,
  }) {
    return _request(
      'POST',
      FriendshipEndpoints.rejectRequest(requestId),
      FriendRequestResponse.fromJson,
      cancelToken: cancelToken,
    );
  }

  Future<ApiResponse<FriendRequestResponse>> cancelRequest({
    required String requestId,
    CancelToken? cancelToken,
  }) {
    return _request(
      'POST',
      FriendshipEndpoints.cancelRequest(requestId),
      FriendRequestResponse.fromJson,
      cancelToken: cancelToken,
    );
  }

  // ==========================================
  // BLOCK LIST
  // ==========================================

  Future<ApiResponse<SocialPage<BlockedUser>>> getBlockedUsers({
    int page = 1,
    int pageSize = 20,
    CancelToken? cancelToken,
  }) {
    return _request(
      'GET',
      FriendshipEndpoints.blocks,
      (json) => SocialPage<BlockedUser>.fromJson(json, BlockedUser.fromJson),
      query: _pagination(page, pageSize),
      cancelToken: cancelToken,
    );
  }

  Future<ApiResponse<SocialCompleted>> blockUser({
    required SocialTargetRequest target,
    CancelToken? cancelToken,
  }) {
    return _request(
      'POST',
      FriendshipEndpoints.blocks,
      SocialCompleted.fromJson,
      data: target.toJson(),
      cancelToken: cancelToken,
    );
  }

  Future<ApiResponse<SocialCompleted>> unblockUser({
    required SocialTargetRequest target,
    CancelToken? cancelToken,
  }) {
    return _request(
      'POST',
      FriendshipEndpoints.unblock,
      SocialCompleted.fromJson,
      data: target.toJson(),
      cancelToken: cancelToken,
    );
  }

  // ==========================================
  // PRIVACY
  // ==========================================

  Future<ApiResponse<SocialPrivacy>> getPrivacy({CancelToken? cancelToken}) {
    return _request(
      'GET',
      FriendshipEndpoints.privacy,
      SocialPrivacy.fromJson,
      cancelToken: cancelToken,
    );
  }

  Future<ApiResponse<SocialPrivacy>> updatePrivacy({
    required SocialPrivacy privacy,
    CancelToken? cancelToken,
  }) {
    return _request(
      'PUT',
      FriendshipEndpoints.privacy,
      SocialPrivacy.fromJson,
      data: privacy.toJson(),
      cancelToken: cancelToken,
    );
  }

  // ==========================================
  // PRESENCE
  // ==========================================

  Future<List<SocialPresenceBatchItem>> getPresenceBatch({
    required List<SocialTargetRequest> targets,
    CancelToken? cancelToken,
  }) async {
    if (targets.isEmpty) {
      return const [];
    }

    if (targets.length > 50) {
      throw ArgumentError('Maximum 50 presence targets.');
    }

    final response = await _dio.request<dynamic>(
      FriendshipEndpoints.presenceBatch,
      data: {'targets': targets.map((target) => target.toJson()).toList()},
      options: _sessionOptions('POST'),
      cancelToken: cancelToken,
    );

    AuthStorage.instance.ensureCurrentGeneration(_generation);

    final json = _asMap(response.data);
    final status = response.statusCode ?? 0;
    final data = json['data'];

    if (status < 200 ||
        status >= 300 ||
        json['success'] != true ||
        data is! List) {
      throw const FormatException('Invalid presence batch response.');
    }

    final requestedIds = targets.map((target) => target.publicId).toSet();

    final seen = <String>{};
    final results = <SocialPresenceBatchItem>[];

    for (final value in data) {
      final item = SocialPresenceBatchItem.fromJson(_asMap(value));

      if (!requestedIds.contains(item.publicId) || !seen.add(item.publicId)) {
        throw const FormatException('Unexpected presence target.');
      }

      results.add(item);
    }

    return List.unmodifiable(results);
  }

  Future<ApiResponse<SocialPresence>> getPresence({
    required SocialTargetRequest target,
    CancelToken? cancelToken,
  }) {
    return _request(
      'POST',
      FriendshipEndpoints.presence,
      SocialPresence.fromJson,
      data: target.toJson(),
      cancelToken: cancelToken,
    );
  }

  // ==========================================
  // USER REPORT
  // ==========================================

  Future<ApiResponse<UserReportResponse>> reportUser({
    required UserReportRequest request,
    CancelToken? cancelToken,
  }) {
    return _request(
      'POST',
      FriendshipEndpoints.reportUser,
      UserReportResponse.fromJson,
      data: request.toJson(),
      cancelToken: cancelToken,
    );
  }

  // ==========================================
  // FRIEND LEADERBOARD
  // ==========================================

  Future<ApiResponse<FriendLeaderboard>> getLeaderboard({
    String mode = 'daily',
    String period = 'daily',
    int? durationSeconds,
    int limit = 100,
    CancelToken? cancelToken,
  }) {
    return _request(
      'GET',
      FriendshipEndpoints.leaderboard,
      FriendLeaderboard.fromJson,
      query: {
        'mode': mode,
        'period': period,
        'limit': limit,
        'durationSeconds': ?durationSeconds,
      },
      cancelToken: cancelToken,
    );
  }
}
