import 'package:dio/dio.dart';

import '../../../core/models/api_response.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/auth_storage.dart';

import '../models/practice_action_request.dart';
import '../models/practice_enums.dart';
import '../models/practice_history.dart';
import '../models/practice_insights.dart';
import '../models/practice_session.dart';
import '../models/practice_start_request.dart';
import '../models/practice_stats.dart';
import '../models/practice_theme_stats.dart';

import 'practice_endpoints.dart';

class PracticeApiService {
  PracticeApiService({Dio? dio})
      : _dio = dio ?? ApiClient.dio,
        _generation = AuthStorage.instance.sessionGeneration;

  final Dio _dio;
  final int _generation;

  Options _sessionOptions() {
    AuthStorage.instance.ensureCurrentGeneration(_generation);

    return Options(
      extra: {
        ApiClient.sessionGenerationKey: _generation,
      },
    );
  }

  Map<String, dynamic> _asMap(Object? value) {
    if (value is! Map) {
      throw const FormatException(
        'Invalid Practice response object.',
      );
    }

    return Map<String, dynamic>.from(value);
  }

  ApiResponse<T> _parse<T>(
    Response<dynamic> response,
    T Function(dynamic) parser,
  ) {
    AuthStorage.instance.ensureCurrentGeneration(_generation);

    final json = _asMap(response.data);
    final status = response.statusCode ?? 0;

    json['status'] ??= status;

    final successful =
        status >= 200 &&
        status < 300 &&
        json['success'] == true;

    if (!successful) {
      json['success'] = false;
      json['data'] = null;
    } else if (json['data'] == null) {
      throw const FormatException(
        'Missing Practice response data.',
      );
    }

    return ApiResponse<T>.fromJson(
      json,
      fromJsonT: parser,
    );
  }

  // Antrenman başlatma.

  Future<ApiResponse<PracticeSession>> start({
    required String clientId,
    required PracticeStartRequest request,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.post(
      PracticeEndpoints.start,
      queryParameters: {'clientId': clientId},
      data: request.toJson(),
      options: _sessionOptions(),
      cancelToken: cancelToken,
    );

    return _parse(
      response,
      (json) => PracticeSession.fromJson(_asMap(json)),
    );
  }

  // Mevcut oturumu sorgulama.

  Future<ApiResponse<PracticeSession>> getSession({
    required String sessionId,
    required String clientId,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get(
      PracticeEndpoints.session(sessionId),
      queryParameters: {'clientId': clientId},
      options: _sessionOptions(),
      cancelToken: cancelToken,
    );

    return _parse(
      response,
      (json) => PracticeSession.fromJson(_asMap(json)),
    );
  }

  // Hamle, ipucu, atlama, çözüm gösterme,
  // sonraki bulmaca ve oturum bitirme.

  Future<ApiResponse<PracticeSession>> applyAction({
    required String sessionId,
    required String clientId,
    required PracticeActionRequest request,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.post(
      PracticeEndpoints.action(sessionId),
      queryParameters: {'clientId': clientId},
      data: request.toJson(),
      options: _sessionOptions(),
      cancelToken: cancelToken,
    );

    return _parse(
      response,
      (json) => PracticeSession.fromJson(_asMap(json)),
    );
  }

  // Tema kataloğu.

  Future<ApiResponse<List<String>>> getThemes({
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get(
      PracticeEndpoints.themes,
      options: _sessionOptions(),
      cancelToken: cancelToken,
    );

    return _parse<List<String>>(
      response,
      (json) => List<String>.unmodifiable(json as List),
    );
  }

  // Genel kullanıcı istatistikleri.

  Future<ApiResponse<PracticeStats>> getStats({
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get(
      PracticeEndpoints.stats,
      options: _sessionOptions(),
      cancelToken: cancelToken,
    );

    return _parse(
      response,
      (json) => PracticeStats.fromJson(_asMap(json)),
    );
  }

  // Tema bazlı istatistikler.

  Future<ApiResponse<List<PracticeThemeStats>>> getThemeStats({
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get(
      PracticeEndpoints.themeStats,
      options: _sessionOptions(),
      cancelToken: cancelToken,
    );

    return _parse(
      response,
      (json) => List<PracticeThemeStats>.unmodifiable(
        (json as List).map(
          (item) => PracticeThemeStats.fromJson(_asMap(item)),
        ),
      ),
    );
  }

  // Güçlü ve zayıf temalar.

  Future<ApiResponse<PracticeInsights>> getInsights({
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get(
      PracticeEndpoints.insights,
      options: _sessionOptions(),
      cancelToken: cancelToken,
    );

    return _parse(
      response,
      (json) => PracticeInsights.fromJson(_asMap(json)),
    );
  }

  // Sayfalı antrenman geçmişi.

  Future<ApiResponse<PracticeHistory>> getHistory({
    int page = 1,
    int pageSize = 20,
    PracticePuzzleOutcome? outcome,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get(
      PracticeEndpoints.history,
      queryParameters: {
        'page': page,
        'pageSize': pageSize,
        if (outcome != null) 'outcome': outcome.wireValue,
      },
      options: _sessionOptions(),
      cancelToken: cancelToken,
    );

    return _parse(
      response,
      (json) => PracticeHistory.fromJson(_asMap(json)),
    );
  }
}