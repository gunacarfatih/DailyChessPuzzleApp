
import 'package:daily_chess_puzzle/core/models/api_response.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('localizes known API error codes and retains metadata', () {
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
    expect(response.message, 'E-posta veya şifre hatalı.');
    expect(response.traceId, 'trace-123');
    expect(response.timestamp, DateTime.utc(2026, 11, 20, 10));
    expect(response.errors, ['detail']);
  });

  test('uses server message for unknown codes and supports typed data', () {
    final response = ApiResponse<int>.fromJson(
      {
        'success': true,
        'message': 'ok',
        'data': {'value': 42},
      },
      fromJsonT: (json) =>
      (json as Map<String, dynamic>)['value'] as int,
    );

    expect(response.message, 'ok');
    expect(response.data, 42);
  });

  group('Profile API error localization', () {
    const messages = <String, String>{
      'INVALID_ACCESS_TOKEN':
      'Oturumunuz doğrulanamadı.',
      'FORBIDDEN':
      'Bu işlemi gerçekleştirmek için yetkiniz bulunmuyor.',
      'PROFILE_ATTEMPT_NOT_FOUND':
      'Bulmaca geçmişi kaydı bulunamadı.',
      'RESOURCE_NOT_FOUND':
      'İstenen kayıt bulunamadı.',
      'VALIDATION_ERROR':
      'Lütfen girdiğiniz bilgileri kontrol edin.',
      'BAD_REQUEST':
      'Geçersiz istek.',
      'RATE_LIMIT_EXCEEDED':
      'Çok fazla istek gönderdiniz. Biraz sonra tekrar deneyin.',
      'INTERNAL_SERVER_ERROR':
      'Sunucuda bir hata oluştu. Lütfen daha sonra tekrar deneyin.',
    };

    const statuses = <String, int>{
      'INVALID_ACCESS_TOKEN': 401,
      'FORBIDDEN': 403,
      'PROFILE_ATTEMPT_NOT_FOUND': 404,
      'RESOURCE_NOT_FOUND': 404,
      'VALIDATION_ERROR': 400,
      'BAD_REQUEST': 400,
      'RATE_LIMIT_EXCEEDED': 429,
      'INTERNAL_SERVER_ERROR': 500,
    };

    for (final entry in messages.entries) {
      test('localizes ${entry.key}', () {
        final response = ApiResponse<Object>.fromJson({
          'success': false,
          'status': statuses[entry.key],
          'message': 'Raw server message',
          'errorCode': entry.key,
          'data': null,
          'errors': null,
          'traceId': 'profile-error-trace',
          'timestamp': '2026-11-30T10:00:00Z',
        });

        expect(response.success, isFalse);
        expect(response.status, statuses[entry.key]);
        expect(response.errorCode, entry.key);
        expect(response.message, entry.value);
        expect(response.data, isNull);
        expect(response.errors, isEmpty);
        expect(response.traceId, 'profile-error-trace');
        expect(
          response.timestamp,
          DateTime.utc(2026, 11, 30, 10),
        );
      });
    }
  });

  group('Profile response parsing', () {
    test('parses successful profile response', () {
      final response =
      ApiResponse<Map<String, dynamic>>.fromJson({
        'success': true,
        'status': 200,
        'message': 'Success',
        'errorCode': null,
        'traceId': 'profile-success-trace',
        'timestamp': '2026-11-30T10:00:00Z',
        'errors': null,
        'data': {
          'xp': 375,
          'level': 2,
          'rank': 'Bronze',
          'currentStreak': 1,
          'bestStreak': 1,
          'solved': 2,
          'dailySolved': 1,
          'bonusSolved': 1,
        },
      });

      expect(response.success, isTrue);
      expect(response.status, 200);
      expect(response.message, 'Success');
      expect(response.errorCode, isNull);
      expect(response.errors, isEmpty);
      expect(response.traceId, 'profile-success-trace');
      expect(response.timestamp?.isUtc, isTrue);

      final data = response.data!;

      expect(data['xp'], 375);
      expect(data['level'], 2);
      expect(data['rank'], 'Bronze');
      expect(data['currentStreak'], 1);
      expect(data['bestStreak'], 1);
      expect(data['solved'], 2);
      expect(data['dailySolved'], 1);
      expect(data['bonusSolved'], 1);
    });

    test('null data does not invoke typed decoder', () {
      var decoderCalled = false;

      final response = ApiResponse<int>.fromJson(
        {
          'success': false,
          'status': 404,
          'errorCode': 'PROFILE_ATTEMPT_NOT_FOUND',
          'message': 'Not found',
          'data': null,
          'errors': null,
          'traceId': 'missing-attempt-trace',
          'timestamp': '2026-11-30T10:00:00Z',
        },
        fromJsonT: (_) {
          decoderCalled = true;
          return 0;
        },
      );

      expect(decoderCalled, isFalse);
      expect(response.data, isNull);
      expect(response.errors, isEmpty);
      expect(response.traceId, 'missing-attempt-trace');
      expect(
        response.timestamp,
        DateTime.utc(2026, 11, 30, 10),
      );
    });

    test('invalid timestamp is parsed as null', () {
      final response = ApiResponse<Object>.fromJson({
        'success': false,
        'timestamp': 'invalid-timestamp',
      });

      expect(response.timestamp, isNull);
    });

    test('non-list errors field is safely ignored', () {
      final response = ApiResponse<Object>.fromJson({
        'success': false,
        'status': 400,
        'errors': 'unexpected error format',
      });

      expect(response.errors, isEmpty);
    });

    test('unknown error code preserves server message', () {
      final response = ApiResponse<Object>.fromJson({
        'success': false,
        'status': 409,
        'errorCode': 'UNKNOWN_FUTURE_ERROR',
        'message': 'Custom server message',
        'data': null,
      });

      expect(response.success, isFalse);
      expect(response.status, 409);
      expect(response.errorCode, 'UNKNOWN_FUTURE_ERROR');
      expect(response.message, 'Custom server message');
    });

    test('missing optional fields are safely handled', () {
      final response =
      ApiResponse<Object>.fromJson({});

      expect(response.success, isFalse);
      expect(response.message, isNull);
      expect(response.status, isNull);
      expect(response.data, isNull);
      expect(response.errors, isEmpty);
      expect(response.errorCode, isNull);
      expect(response.traceId, isNull);
      expect(response.timestamp, isNull);
    });
  });
}
