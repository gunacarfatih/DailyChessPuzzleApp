import 'package:dio/dio.dart';

import '../../../core/models/api_response.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/auth_storage.dart';
import '../models/rush_history.dart';
import '../models/rush_leaderboard.dart';
import '../models/rush_move_request.dart';
import '../models/rush_session.dart';
import '../models/rush_stats.dart';
import 'rush_endpoints.dart';

class RushApiService {
  RushApiService({Dio? dio})
    : _dio = dio ?? ApiClient.dio,
      _generation = AuthStorage.instance.sessionGeneration;

  final Dio _dio;
  final int _generation;

  Options _sessionOptions() {
    AuthStorage.instance.ensureCurrentGeneration(_generation);

    return Options(extra: {ApiClient.sessionGenerationKey: _generation});
  }

  void _ensureCurrentSession() {
    AuthStorage.instance.ensureCurrentGeneration(_generation);
  }

  Future<ApiResponse<RushSession>> start({
    required int durationSeconds,
    required String clientId,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.post(
      RushEndpoints.start,
      data: {'durationSeconds': durationSeconds},
      queryParameters: {'clientId': clientId},
      options: _sessionOptions(),
      cancelToken: cancelToken,
    );

    return _parse(response, RushSession.fromJson);
  }

  Future<ApiResponse<RushSession>> getSession({
    required String sessionId,
    required String clientId,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get(
      RushEndpoints.session(sessionId),
      queryParameters: {'clientId': clientId},
      options: _sessionOptions(),
      cancelToken: cancelToken,
    );

    return _parse(response, RushSession.fromJson);
  }

  Future<ApiResponse<RushSession>> abandon({
    required String sessionId,
    required String clientId,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.post(
      '${RushEndpoints.session(sessionId)}/abandon',
      queryParameters: {'clientId': clientId},
      options: _sessionOptions(),
      cancelToken: cancelToken,
    );

    return _parse(response, RushSession.fromJson);
  }

  Future<ApiResponse<RushSession>> submitMove({
    required String sessionId,
    required String clientId,
    required RushMoveRequest request,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.post(
      RushEndpoints.move(sessionId),
      data: request.toJson(),
      queryParameters: {'clientId': clientId},
      options: _sessionOptions(),
      cancelToken: cancelToken,
    );

    return _parse(response, RushSession.fromJson);
  }

  Future<ApiResponse<RushLeaderboard>> getLeaderboard({
    int durationSeconds = 180,
    String period = 'alltime',
    String? country,
    int limit = 50,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get(
      RushEndpoints.leaderboard,
      queryParameters: {
        'durationSeconds': durationSeconds,
        'period': period,
        'limit': limit,
        'country': ?country,
      },
      options: _sessionOptions(),
      cancelToken: cancelToken,
    );

    return _parse(response, RushLeaderboard.fromJson);
  }

  Future<ApiResponse<RushStats>> getStats({
    int durationSeconds = 180,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get(
      RushEndpoints.stats,
      queryParameters: {'durationSeconds': durationSeconds},
      options: _sessionOptions(),
      cancelToken: cancelToken,
    );

    return _parse(response, RushStats.fromJson);
  }

  Future<ApiResponse<RushHistory>> getHistory({
    int? durationSeconds,
    int page = 1,
    int pageSize = 20,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get(
      RushEndpoints.history,
      queryParameters: {
        'durationSeconds': ?durationSeconds,
        'page': page,
        'pageSize': pageSize,
      },
      options: _sessionOptions(),
      cancelToken: cancelToken,
    );

    return _parse(response, RushHistory.fromJson);
  }

  ApiResponse<T> _parse<T>(
    Response<dynamic> response,
    T Function(Map<String, dynamic>) parser,
  ) {
    _ensureCurrentSession();

    final raw = response.data;

    if (raw is! Map) {
      throw const FormatException('Invalid Rush API response.');
    }

    final json = Map<String, dynamic>.from(raw);
    final status = response.statusCode;

    final success =
        status != null &&
        status >= 200 &&
        status < 300 &&
        json['success'] == true;

    if (!success) {
      json['success'] = false;
      json['data'] = null;
    } else if (json['data'] is! Map) {
      throw const FormatException('Invalid Rush API response data.');
    }

    json['status'] = status;

    return ApiResponse<T>.fromJson(
      json,
      fromJsonT: (data) => parser(Map<String, dynamic>.from(data as Map)),
    );
  }
}
