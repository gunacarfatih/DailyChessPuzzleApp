import 'package:dio/dio.dart';

import 'api_response.dart';

enum ApiFailureKind {
  api,
  connection,
  timeout,
  cancelled,
  authentication,
  invalidResponse,
  unknown,
}

class ApiFailure implements Exception {
  final ApiFailureKind kind;
  final String? errorCode;
  final int? status;
  final String? message;
  final String? traceId;

  const ApiFailure({
    this.kind = ApiFailureKind.unknown,
    this.errorCode,
    this.status,
    this.message,
    this.traceId,
  });

  factory ApiFailure.fromResponse(ApiResponse<dynamic> response) {
    return ApiFailure(
      kind: ApiFailureKind.api,
      errorCode: response.errorCode,
      status: response.status,
      message: response.message,
      traceId: response.traceId,
    );
  }

  factory ApiFailure.fromDioException(DioException error) {
    final raw = error.response?.data;
    final status = error.response?.statusCode;

    final clientCode = error.error is String ? error.error as String : null;

    const authenticationCodes = <String>{
      'AUTH_REQUIRED',
      'AUTHENTICATION_REQUIRED',
      'UNAUTHORIZED',
      'AUTH_SESSION_CHANGED',
      'AUTH_SESSION_EXPIRED',
      'AUTH_REFRESH_TEMPORARILY_UNAVAILABLE',
      'AUTH_REQUEST_FAILED',
      'AUTH_RESPONSE_FAILED',
      'AUTH_PROVIDER_DISPOSED',
    };

    if (authenticationCodes.contains(clientCode)) {
      return ApiFailure(
        kind: ApiFailureKind.authentication,
        errorCode: clientCode,
        status: status,
        message: error.message,
      );
    }

    if (error.type == DioExceptionType.cancel) {
      return ApiFailure(
        kind: ApiFailureKind.cancelled,
        status: status,
        message: error.message,
      );
    }

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.transformTimeout) {
      return ApiFailure(
        kind: ApiFailureKind.timeout,
        status: status,
        message: error.message,
      );
    }

    if (raw is Map) {
      final rawStatus = raw['status'];
      final resolvedStatus =
          status ?? (rawStatus is num ? rawStatus.toInt() : null);
      final errorCode = raw['errorCode']?.toString();

      return ApiFailure(
        kind: resolvedStatus == 408 || resolvedStatus == 504
            ? ApiFailureKind.timeout
            : ApiFailureKind.api,
        errorCode: errorCode,
        status: resolvedStatus,
        message: raw['message']?.toString(),
        traceId: raw['traceId']?.toString(),
      );
    }

    final kind = switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout => ApiFailureKind.timeout,

      DioExceptionType.connectionError ||
      DioExceptionType.badCertificate => ApiFailureKind.connection,

      DioExceptionType.badResponse =>
        status == 408 || status == 504
            ? ApiFailureKind.timeout
            : ApiFailureKind.api,

      DioExceptionType.cancel => ApiFailureKind.cancelled,

      DioExceptionType.unknown =>
        error.error is Exception
            ? ApiFailureKind.connection
            : ApiFailureKind.unknown,
    };

    return ApiFailure(kind: kind, status: status, message: error.message);
  }

  factory ApiFailure.fromException(Object error) {
    if (error is ApiFailure) {
      return error;
    }

    if (error is DioException) {
      return ApiFailure.fromDioException(error);
    }

    if (error is StateError) {
      final code = error.message;

      if (code == 'AUTH_REQUIRED' ||
          code == 'AUTH_SESSION_CHANGED' ||
          code == 'AUTH_SESSION_EXPIRED' ||
          code == 'AUTH_PROVIDER_DISPOSED') {
        return ApiFailure(kind: ApiFailureKind.authentication, errorCode: code);
      }
    }

    if (error is FormatException || error is TypeError) {
      return const ApiFailure(kind: ApiFailureKind.invalidResponse);
    }

    return const ApiFailure(kind: ApiFailureKind.unknown);
  }

  bool get isSessionChanged => errorCode == 'AUTH_SESSION_CHANGED';

  bool get isSessionExpired => errorCode == 'AUTH_SESSION_EXPIRED';

  bool get isProviderDisposed => errorCode == 'AUTH_PROVIDER_DISPOSED';

  bool get isTemporaryAuthenticationFailure =>
      errorCode == 'AUTH_REFRESH_TEMPORARILY_UNAVAILABLE';

  bool get shouldSuppressNotification =>
      isCancelled || isSessionChanged || isSessionExpired || isProviderDisposed;

  bool get isCancelled => kind == ApiFailureKind.cancelled;

  bool get isAuthenticationFailure => kind == ApiFailureKind.authentication;

  bool get isConnectionFailure =>
      kind == ApiFailureKind.connection || kind == ApiFailureKind.timeout;

  @override
  String toString() {
    return 'ApiFailure('
        'kind: ${kind.name}, '
        'errorCode: $errorCode, '
        'status: $status, '
        'traceId: $traceId'
        ')';
  }
}
