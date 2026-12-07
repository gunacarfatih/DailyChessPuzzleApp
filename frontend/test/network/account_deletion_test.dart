import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/core/constants/api_constants.dart';
import 'package:daily_chess_puzzle/core/network/api_client.dart';
import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/auth/models/auth_response.dart';
import 'package:daily_chess_puzzle/providers/auth_provider.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);

  final Future<ResponseBody> Function(RequestOptions) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _reply(int status, Map<String, dynamic> data) {
  return ResponseBody.fromString(
    jsonEncode(data),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

ResponseBody _deleted() {
  return _reply(200, {
    'success': true,
    'data': {'deleted': true},
  });
}

ResponseBody _codeSent() {
  return _reply(200, {
    'success': true,
    'data': {
      'accepted': true,
      'expiresInSeconds': 300,
      'resendAfterSeconds': 60,
    },
  });
}

ResponseBody _failure(int status, String errorCode) {
  return _reply(status, {
    'success': false,
    'status': status,
    'errorCode': errorCode,
    'message': 'Test error',
  });
}

AuthResponse _account(int id, String token) {
  return AuthResponse(
    userId: id,
    username: 'user$id',
    email: 'user$id@example.test',
    accessToken: token,
    refreshToken: 'refresh-$token',
    expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
  );
}

Map<String, dynamic> _accountJson(int id, String token) {
  return {
    'userId': id,
    'username': 'user$id',
    'email': 'user$id@example.test',
    'accessToken': token,
    'refreshToken': 'refresh-$token',
    'expiresAtUtc': _account(id, token).expiresAtUtc.toIso8601String(),
    'hasPassword': true,
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final storage = AuthStorage.instance;

  late AuthProvider provider;
  late HttpClientAdapter originalAdapter;

  Future<void> signIn(int id, String token) async {
    final generation = await storage.beginSessionChange();

    await storage.saveSession(
      _account(id, token),
      expectedGeneration: generation,
    );
  }

  void respondWith(Future<ResponseBody> Function(RequestOptions) respond) {
    ApiClient.dio.httpClientAdapter = _Adapter(respond);
  }

  Future<void> expectLoggedIn() async {
    expect(provider.isLoggedIn, isTrue);
    expect(provider.userId, 1);
    expect(await storage.getAccessToken(), 'old');
    expect(await storage.getRefreshToken(), 'refresh-old');
    expect(await storage.getUserId(), 1);
  }

  Future<void> expectLoggedOut() async {
    expect(provider.isLoggedIn, isFalse);
    expect(provider.userId, isNull);
    expect(provider.username, isNull);
    expect(provider.email, isNull);

    expect(await storage.getAccessToken(), isNull);
    expect(await storage.getRefreshToken(), isNull);
    expect(await storage.getUserId(), isNull);
  }

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});

    originalAdapter = ApiClient.dio.httpClientAdapter;

    AuthStorage.onSessionExpired = null;
    ApiClient.refreshAdapterFactory = null;

    await signIn(1, 'old');

    provider = AuthProvider();

    await provider.initialize();

    await expectLoggedIn();
  });

  tearDown(() async {
    provider.dispose();

    ApiClient.dio.httpClientAdapter = originalAdapter;
    ApiClient.refreshAdapterFactory = null;

    AuthStorage.onSessionExpired = null;

    await storage.beginSessionChange();
  });

  test('Account deletion code uses authenticated POST endpoint', () async {
    var requests = 0;

    final generation = storage.sessionGeneration;

    respondWith((options) async {
      requests++;

      expect(options.method, 'POST');

      expect(options.path, ApiConstants.requestAccountDeletionCodeEndpoint);

      expect(options.headers['Authorization'], 'Bearer old');

      expect(options.data, isEmpty);

      return _codeSent();
    });

    final result = await provider.requestAccountDeletionCode();

    expect(result.success, isTrue);
    expect(result.data?['accepted'], isTrue);
    expect(result.data?['expiresInSeconds'], 300);
    expect(result.data?['resendAfterSeconds'], 60);

    expect(requests, 1);
    expect(provider.isLoading, isFalse);
    expect(storage.sessionGeneration, generation);

    await expectLoggedIn();
  });

  test('Password deletion sends password and clears session', () async {
    final generation = storage.sessionGeneration;

    respondWith((options) async {
      expect(options.method, 'DELETE');

      expect(options.path, ApiConstants.deleteAccountEndpoint);

      expect(options.headers['Authorization'], 'Bearer old');

      expect(options.data, {'currentPassword': 'test-password'});

      return _deleted();
    });

    final result = await provider.deleteAccount(
      currentPassword: 'test-password',
    );

    expect(result.success, isTrue);
    expect(provider.isLoading, isFalse);

    expect(storage.sessionGeneration, generation + 1);

    await expectLoggedOut();
  });

  test('OTP deletion sends trimmed code without Google token', () async {
    respondWith((options) async {
      expect(options.method, 'DELETE');

      expect(options.path, ApiConstants.deleteAccountEndpoint);

      expect(options.headers['Authorization'], 'Bearer old');

      expect(options.data, {'verificationCode': '123456'});

      return _deleted();
    });

    final result = await provider.deleteAccount(verificationCode: ' 123456 ');

    expect(result.success, isTrue);
    expect(provider.isLoading, isFalse);

    await expectLoggedOut();
  });

  test('Invalid password preserves the active session', () async {
    final generation = storage.sessionGeneration;

    respondWith((_) async {
      return _failure(400, 'INVALID_CURRENT_PASSWORD');
    });

    final result = await provider.deleteAccount(
      currentPassword: 'wrong-password',
    );

    expect(result.success, isFalse);
    expect(result.errorCode, 'INVALID_CURRENT_PASSWORD');

    expect(provider.isLoading, isFalse);
    expect(storage.sessionGeneration, generation);

    await expectLoggedIn();
  });

  test('Invalid OTP preserves the active session', () async {
    final generation = storage.sessionGeneration;

    respondWith((_) async {
      return _failure(400, 'ACCOUNT_DELETION_CODE_INVALID');
    });

    final result = await provider.deleteAccount(verificationCode: '111111');

    expect(result.success, isFalse);

    expect(result.errorCode, 'ACCOUNT_DELETION_CODE_INVALID');

    expect(provider.isLoading, isFalse);
    expect(storage.sessionGeneration, generation);

    await expectLoggedIn();
  });

  test('OTP cooldown preserves session and backend error code', () async {
    respondWith((_) async {
      return _failure(429, 'ACCOUNT_DELETION_CODE_COOLDOWN');
    });

    final result = await provider.requestAccountDeletionCode();

    expect(result.success, isFalse);

    expect(result.errorCode, 'ACCOUNT_DELETION_CODE_COOLDOWN');

    expect(provider.isLoading, isFalse);

    await expectLoggedIn();
  });

  test('OTP attempt limit does not clear session', () async {
    respondWith((_) async {
      return _failure(429, 'ACCOUNT_DELETION_CODE_ATTEMPT_LIMIT');
    });

    final result = await provider.deleteAccount(verificationCode: '111111');

    expect(result.success, isFalse);

    expect(result.errorCode, 'ACCOUNT_DELETION_CODE_ATTEMPT_LIMIT');

    expect(provider.isLoading, isFalse);

    await expectLoggedIn();
  });

  test('Email delivery failure preserves session', () async {
    respondWith((_) async {
      return _failure(503, 'EMAIL_DELIVERY_FAILED');
    });

    final result = await provider.requestAccountDeletionCode();

    expect(result.success, isFalse);

    expect(result.errorCode, 'EMAIL_DELIVERY_FAILED');

    expect(provider.isLoading, isFalse);

    await expectLoggedIn();
  });

  test('Deletion network failure preserves session', () async {
    respondWith((options) async {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    });

    await expectLater(
      provider.deleteAccount(verificationCode: '123456'),
      throwsA(isA<DioException>()),
    );

    expect(provider.isLoading, isFalse);

    await expectLoggedIn();
  });

  test('Late deletion response cannot clear a new account', () async {
    final entered = Completer<void>();
    final release = Completer<void>();

    respondWith((options) async {
      if (options.path == ApiConstants.deleteAccountEndpoint) {
        entered.complete();

        await release.future;

        return _deleted();
      }

      if (options.path == ApiConstants.loginEndpoint) {
        return _reply(200, {'success': true, 'data': _accountJson(2, 'other')});
      }

      throw StateError('Unexpected endpoint: ${options.path}');
    });

    final pending = provider.deleteAccount(verificationCode: '123456');

    final check = expectLater(
      pending,
      throwsA(
        anyOf(
          isA<StateError>(),
          isA<DioException>().having(
            (error) => error.error,
            'error',
            'AUTH_SESSION_CHANGED',
          ),
        ),
      ),
    );

    try {
      await entered.future.timeout(const Duration(seconds: 5));

      final login = await provider.login(
        email: 'user2@example.test',
        password: 'test-password',
      );

      expect(login.success, isTrue);
      expect(provider.userId, 2);
    } finally {
      release.complete();

      await check;
    }

    expect(provider.isLoggedIn, isTrue);
    expect(provider.userId, 2);
    expect(provider.isLoading, isFalse);

    expect(await storage.getAccessToken(), 'other');

    expect(await storage.getRefreshToken(), 'refresh-other');

    expect(await storage.getUserId(), 2);
  });

  test('Late OTP response cannot affect a new account', () async {
    final entered = Completer<void>();
    final release = Completer<void>();

    respondWith((options) async {
      if (options.path == ApiConstants.requestAccountDeletionCodeEndpoint) {
        entered.complete();

        await release.future;

        return _codeSent();
      }

      if (options.path == ApiConstants.loginEndpoint) {
        return _reply(200, {'success': true, 'data': _accountJson(2, 'other')});
      }

      throw StateError('Unexpected endpoint: ${options.path}');
    });

    final pending = provider.requestAccountDeletionCode();

    final check = expectLater(
      pending,
      throwsA(
        anyOf(
          isA<StateError>(),
          isA<DioException>().having(
            (error) => error.error,
            'error',
            'AUTH_SESSION_CHANGED',
          ),
        ),
      ),
    );

    try {
      await entered.future.timeout(const Duration(seconds: 5));

      final login = await provider.login(
        email: 'user2@example.test',
        password: 'test-password',
      );

      expect(login.success, isTrue);
    } finally {
      release.complete();

      await check;
    }

    expect(provider.isLoggedIn, isTrue);
    expect(provider.userId, 2);
    expect(provider.isLoading, isFalse);

    expect(await storage.getAccessToken(), 'other');

    expect(await storage.getRefreshToken(), 'refresh-other');
  });
}
