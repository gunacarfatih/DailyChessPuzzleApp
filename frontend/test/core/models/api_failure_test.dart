import 'package:daily_chess_puzzle/core/models/api_failure.dart';
import 'package:daily_chess_puzzle/core/models/api_response.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps API codes and metadata while preserving backend diagnostics', () {
    final response = ApiResponse<Object>.fromJson({
      'success': false,
      'status': 409,
      'errorCode': 'BONUS_TIME_EXPIRED',
      'message': 'server-only detail',
      'traceId': 'trace-id',
    });

    final failure = ApiFailure.fromResponse(response);

    expect(failure.kind, ApiFailureKind.api);
    expect(failure.errorCode, 'BONUS_TIME_EXPIRED');
    expect(failure.status, 409);
    expect(failure.message, 'server-only detail');
    expect(failure.traceId, 'trace-id');
  });

  for (final status in [408, 504]) {
    test('classifies HTTP $status as a timeout', () {
      final failure = ApiFailure.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/api/test'),
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: RequestOptions(path: '/api/test'),
            statusCode: status,
            data: {'status': status, 'errorCode': 'UNKNOWN_ERROR'},
          ),
        ),
      );

      expect(failure.kind, ApiFailureKind.timeout);
      expect(failure.status, status);
    });
  }

  test('classifies each Dio timeout type as a timeout', () {
    for (final type in [
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.transformTimeout,
    ]) {
      final failure = ApiFailure.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/api/test'),
          type: type,
        ),
      );

      expect(failure.kind, ApiFailureKind.timeout, reason: '$type');
    }
  });

  test('Dio timeout type takes precedence over response body status', () {
    final failure = ApiFailure.fromDioException(
      DioException(
        requestOptions: RequestOptions(path: '/api/test'),
        type: DioExceptionType.receiveTimeout,
        response: Response(
          requestOptions: RequestOptions(path: '/api/test'),
          statusCode: 500,
          data: {'status': 500, 'errorCode': 'INTERNAL_SERVER_ERROR'},
        ),
      ),
    );

    expect(failure.kind, ApiFailureKind.timeout);
    expect(failure.status, 500);
  });

  test('distinguishes real request cancellation from auth state signals', () {
    final cancelled = ApiFailure.fromDioException(
      DioException(
        requestOptions: RequestOptions(path: '/api/test'),
        type: DioExceptionType.cancel,
      ),
    );
    final sessionChanged = ApiFailure.fromDioException(
      DioException(
        requestOptions: RequestOptions(path: '/api/test'),
        type: DioExceptionType.cancel,
        error: 'AUTH_SESSION_CHANGED',
      ),
    );
    final temporaryRefresh = ApiFailure.fromDioException(
      DioException(
        requestOptions: RequestOptions(path: '/api/test'),
        type: DioExceptionType.cancel,
        error: 'AUTH_REFRESH_TEMPORARILY_UNAVAILABLE',
      ),
    );

    expect(cancelled.isCancelled, isTrue);
    expect(cancelled.shouldSuppressNotification, isTrue);
    expect(sessionChanged.isSessionChanged, isTrue);
    expect(sessionChanged.shouldSuppressNotification, isTrue);
    expect(temporaryRefresh.isTemporaryAuthenticationFailure, isTrue);
    expect(temporaryRefresh.shouldSuppressNotification, isFalse);
  });

  test('recognizes AUTH_REQUIRED as a client authentication signal', () {
    final failure = ApiFailure.fromException(StateError('AUTH_REQUIRED'));

    expect(failure.kind, ApiFailureKind.authentication);
    expect(failure.errorCode, 'AUTH_REQUIRED');
  });
}
