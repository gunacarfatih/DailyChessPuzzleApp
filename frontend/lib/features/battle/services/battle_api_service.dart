import 'package:dio/dio.dart';

import '../../../core/models/api_response.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/auth_storage.dart';

import '../models/battle.dart';
import 'battle_endpoints.dart';

class BattleApiService {
  BattleApiService({Dio? dio})
    : _dio = dio ?? ApiClient.dio,
      _generation = AuthStorage.instance.sessionGeneration;

  final Dio _dio;
  final int _generation;

  int get sessionGeneration => _generation;

  bool get isCurrentSession =>
      AuthStorage.instance.sessionGeneration == _generation;

  void _ensureCurrentSession() {
    if (!isCurrentSession) {
      throw StateError('AUTH_SESSION_CHANGED');
    }
  }

  static Map<String, dynamic> _map(Object? value) {
    if (value is! Map) {
      throw const FormatException('Invalid Battle response object');
    }

    return Map<String, dynamic>.from(value);
  }

  static T Function(Object?) _object<T>(
    T Function(Map<String, dynamic>) parser,
  ) {
    return (value) => parser(_map(value));
  }

  static List<T> _list<T>(
    Object? value,
    T Function(Map<String, dynamic>) parser,
  ) {
    if (value is! List) {
      throw const FormatException('Invalid Battle response list');
    }

    return List<T>.unmodifiable(value.map((item) => parser(_map(item))));
  }

  Future<ApiResponse<T>> _request<T>({
    required String method,
    required String path,
    required T Function(Object?) parser,
    bool allowNull = false,
    Map<String, dynamic>? query,
    Object? data,
    CancelToken? cancelToken,
  }) async {
    _ensureCurrentSession();

    final token = await AuthStorage.instance.getAccessToken();

    _ensureCurrentSession();

    if (token == null || token.isEmpty) {
      throw StateError('AUTH_SESSION_EXPIRED');
    }

    final response = await _dio.request<dynamic>(
      path,
      data: data,
      queryParameters: query,
      cancelToken: cancelToken,
      options: Options(
        method: method,
        headers: {'Authorization': 'Bearer $token'},
        extra: {ApiClient.sessionGenerationKey: _generation},
      ),
    );

    _ensureCurrentSession();

    final envelope = _map(response.data);
    final status = response.statusCode ?? 0;

    if (envelope['success'] is! bool) {
      throw const FormatException('Invalid Battle response envelope');
    }

    final successful =
        status >= 200 && status < 300 && envelope['success'] == true;

    envelope['status'] ??= status;

    if (!successful) {
      envelope['success'] = false;
      envelope['data'] = null;
    } else if (!allowNull && envelope['data'] == null) {
      throw const FormatException('Missing Battle response data');
    }

    return ApiResponse<T>.fromJson(envelope, fromJsonT: (json) => parser(json));
  }

  // ========================================
  // MATCH
  // ========================================

  Future<ApiResponse<BattleSession>> getActive({CancelToken? cancelToken}) =>
      _request(
        method: 'GET',
        path: BattleEndpoints.active,
        parser: _object(BattleSession.fromJson),
        allowNull: true,
        cancelToken: cancelToken,
      );

  Future<ApiResponse<BattleSession>> getMatch({
    required String matchId,
    CancelToken? cancelToken,
  }) => _request(
    method: 'GET',
    path: BattleEndpoints.match(matchId),
    parser: _object(BattleSession.fromJson),
    cancelToken: cancelToken,
  );

  Future<ApiResponse<BattleSession>> ready({
    required String matchId,
    CancelToken? cancelToken,
  }) => _request(
    method: 'POST',
    path: BattleEndpoints.ready(matchId),
    parser: _object(BattleSession.fromJson),
    cancelToken: cancelToken,
  );

  Future<ApiResponse<BattleSession>> applyAction({
    required String matchId,
    required BattleActionRequest request,
    CancelToken? cancelToken,
  }) => _request(
    method: 'POST',
    path: BattleEndpoints.actions(matchId),
    data: request.toJson(),
    parser: _object(BattleSession.fromJson),
    cancelToken: cancelToken,
  );

  // ========================================
  // MATCHMAKING
  // ========================================

  Future<ApiResponse<BattleQueueResponse>> enqueue({
    required int durationSeconds,
    CancelToken? cancelToken,
  }) {
    if (durationSeconds != 180 && durationSeconds != 300) {
      throw ArgumentError.value(
        durationSeconds,
        'durationSeconds',
        'Unsupported Battle duration',
      );
    }

    return _request(
      method: 'POST',
      path: BattleEndpoints.queue,
      data: {'durationSeconds': durationSeconds},
      parser: _object(BattleQueueResponse.fromJson),
      cancelToken: cancelToken,
    );
  }

  Future<ApiResponse<BattleQueueTicket>> getQueue({CancelToken? cancelToken}) =>
      _request(
        method: 'GET',
        path: BattleEndpoints.queue,
        parser: _object(BattleQueueTicket.fromJson),
        allowNull: true,
        cancelToken: cancelToken,
      );

  Future<ApiResponse<BattleQueueStatus>> cancelQueue({
    required String ticketId,
    CancelToken? cancelToken,
  }) => _request(
    method: 'DELETE',
    path: BattleEndpoints.cancelQueue(ticketId),
    parser: BattleQueueStatus.fromJson,
    cancelToken: cancelToken,
  );

  // ========================================
  // INVITATIONS
  // ========================================

  Future<ApiResponse<BattleInvitation>> sendInvitation({
    required BattleInvitationRequest request,
    CancelToken? cancelToken,
  }) => _request(
    method: 'POST',
    path: BattleEndpoints.invitations,
    data: request.toJson(),
    parser: _object(BattleInvitation.fromJson),
    cancelToken: cancelToken,
  );

  Future<ApiResponse<BattleInvitation>> getInvitation({
    required String invitationId,
    CancelToken? cancelToken,
  }) => _request(
    method: 'GET',
    path: BattleEndpoints.invitation(invitationId),
    parser: _object(BattleInvitation.fromJson),
    cancelToken: cancelToken,
  );

  Future<ApiResponse<List<BattleInvitation>>> getIncomingInvitations({
    CancelToken? cancelToken,
  }) => _request(
    method: 'GET',
    path: BattleEndpoints.incomingInvitations,
    parser: (json) => _list(json, BattleInvitation.fromJson),
    cancelToken: cancelToken,
  );

  Future<ApiResponse<List<BattleInvitation>>> getOutgoingInvitations({
    CancelToken? cancelToken,
  }) => _request(
    method: 'GET',
    path: BattleEndpoints.outgoingInvitations,
    parser: (json) => _list(json, BattleInvitation.fromJson),
    cancelToken: cancelToken,
  );

  Future<ApiResponse<BattleInvitation>> acceptInvitation({
    required String invitationId,
    CancelToken? cancelToken,
  }) => _request(
    method: 'POST',
    path: BattleEndpoints.acceptInvitation(invitationId),
    parser: _object(BattleInvitation.fromJson),
    cancelToken: cancelToken,
  );

  Future<ApiResponse<BattleInvitation>> rejectInvitation({
    required String invitationId,
    CancelToken? cancelToken,
  }) => _request(
    method: 'POST',
    path: BattleEndpoints.rejectInvitation(invitationId),
    parser: _object(BattleInvitation.fromJson),
    cancelToken: cancelToken,
  );

  Future<ApiResponse<BattleInvitation>> cancelInvitation({
    required String invitationId,
    CancelToken? cancelToken,
  }) => _request(
    method: 'POST',
    path: BattleEndpoints.cancelInvitation(invitationId),
    parser: _object(BattleInvitation.fromJson),
    cancelToken: cancelToken,
  );

  // ========================================
  // PROFILE AND HISTORY
  // ========================================

  Future<ApiResponse<BattleProfile>> getProfile({CancelToken? cancelToken}) =>
      _request(
        method: 'GET',
        path: BattleEndpoints.profile,
        parser: _object(BattleProfile.fromJson),
        cancelToken: cancelToken,
      );

  Future<ApiResponse<List<BattleHistoryItem>>> getHistory({
    int page = 1,
    int pageSize = 20,
    BattleMatchType? type,
    CancelToken? cancelToken,
  }) => _request(
    method: 'GET',
    path: BattleEndpoints.history,
    query: {
      'page': page,
      'pageSize': pageSize,
      if (type != null) 'type': type.wireValue,
    },
    parser: (json) => _list(json, BattleHistoryItem.fromJson),
    cancelToken: cancelToken,
  );
}
