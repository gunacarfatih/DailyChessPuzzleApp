import 'package:dio/dio.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/models/api_response.dart';
import '../../../core/network/api_client.dart';

import '../models/profile_summary.dart';
import '../models/profile_history_response.dart';
import '../models/profile_watch_data.dart';

class ProfileApiService {
  final Dio _dio;

  ProfileApiService({Dio? dio}) : _dio = dio ?? ApiClient.dio;

  // ---------------------------------------------------------
  // PROFILE SUMMARY
  // ---------------------------------------------------------

  Future<ApiResponse<ProfileSummary>> getProfile({
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get(
      ApiConstants.profileEndpoint,
      cancelToken: cancelToken,
    );

    return _parseResponse<ProfileSummary>(response, ProfileSummary.fromJson);
  }

  // ---------------------------------------------------------
  // PROFILE HISTORY
  // ---------------------------------------------------------

  Future<ApiResponse<ProfileHistoryResponse>> getHistory({
    int page = 1,
    int pageSize = 20,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get(
      ApiConstants.profileHistoryEndpoint,
      queryParameters: {
        'page': page.clamp(1, 10000).toInt(),
        'pageSize': pageSize.clamp(1, 50).toInt(),
      },
      cancelToken: cancelToken,
    );

    return _parseResponse<ProfileHistoryResponse>(
      response,
      ProfileHistoryResponse.fromJson,
    );
  }

  // ---------------------------------------------------------
  // WATCH PUZZLE SOLUTION
  // ---------------------------------------------------------

  Future<ApiResponse<ProfileWatchData>> getWatchData(
    int attemptId, {
    CancelToken? cancelToken,
  }) async {
    if (attemptId <= 0) {
      throw ArgumentError.value(
        attemptId,
        'attemptId',
        'Attempt ID must be positive.',
      );
    }

    final response = await _dio.get(
      ApiConstants.profileWatchEndpoint(attemptId),
      cancelToken: cancelToken,
    );

    return _parseResponse<ProfileWatchData>(
      response,
      ProfileWatchData.fromJson,
    );
  }

  // ---------------------------------------------------------
  // RESPONSE PARSING
  // ---------------------------------------------------------

  ApiResponse<T> _parseResponse<T>(
    Response<dynamic> response,
    T Function(Map<String, dynamic>) parser,
  ) {
    final raw = response.data;

    if (raw is! Map) {
      throw const FormatException('Invalid profile API response.');
    }

    final json = Map<String, dynamic>.from(raw);
    final statusCode = response.statusCode;

    final isHttpSuccess =
        statusCode != null && statusCode >= 200 && statusCode < 300;

    final isSuccess = isHttpSuccess && json['success'] == true;

    if (!isSuccess) {
      json['success'] = false;
      json['data'] = null;
    } else if (json['data'] is! Map) {
      throw const FormatException('Invalid profile API response data.');
    }

    json['status'] ??= statusCode;

    return ApiResponse<T>.fromJson(
      json,
      fromJsonT: (data) => parser(Map<String, dynamic>.from(data as Map)),
    );
  }
}
