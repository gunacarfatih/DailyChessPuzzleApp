import 'package:daily_chess_puzzle/core/models/api_response.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses response metadata without translating backend messages', () {
    final response = ApiResponse<void>.fromJson({
      'success': false,
      'status': 401,
      'errorCode': 'INVALID_CREDENTIALS',
      'message': 'Raw server message',
      'traceId': 'trace-123',
      'timestamp': '2026-11-20T10:00:00Z',
      'errors': ['detail'],
    });

    expect(response.success, isFalse);
    expect(response.status, 401);
    expect(response.errorCode, 'INVALID_CREDENTIALS');
    expect(response.message, 'Raw server message');
    expect(response.traceId, 'trace-123');
    expect(response.timestamp, DateTime.utc(2026, 11, 20, 10));
    expect(response.errors, ['detail']);
  });

  test('parses typed data and safely ignores invalid optional fields', () {
    final response = ApiResponse<int>.fromJson({
      'success': true,
      'message': 'ok',
      'data': {'value': 42},
      'errors': 'unexpected',
      'timestamp': 'not-a-date',
    }, fromJsonT: (json) => (json as Map<String, dynamic>)['value'] as int);

    expect(response.data, 42);
    expect(response.errors, isEmpty);
    expect(response.timestamp, isNull);
  });

  test('keeps unknown server details available for diagnostics', () {
    final response = ApiResponse<Object>.fromJson({
      'success': false,
      'status': 409,
      'errorCode': 'UNKNOWN_FUTURE_ERROR',
      'message': 'Custom server message',
    });

    expect(response.errorCode, 'UNKNOWN_FUTURE_ERROR');
    expect(response.message, 'Custom server message');
  });
}
