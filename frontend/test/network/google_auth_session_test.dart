import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

import 'package:daily_chess_puzzle/core/constants/api_constants.dart';
import 'package:daily_chess_puzzle/core/network/api_client.dart';
import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/auth/models/auth_response.dart';
import 'package:daily_chess_puzzle/providers/auth_provider.dart';

import '../helpers/fake_google_sign_in_platform.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);

  final Future<ResponseBody> Function(RequestOptions) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => respond(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _reply(int status, Map<String, dynamic> body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

Map<String, dynamic> _accountJson({
  int userId = 1,
  bool hasGoogleAccount = true,
  bool hasPassword = false,
}) {
  return {
    'userId': userId,
    'username': 'user$userId',
    'email': 'user$userId@example.test',
    'accessToken': 'access-$userId',
    'refreshToken': 'refresh-$userId',
    'expiresAtUtc': DateTime.now()
        .toUtc()
        .add(const Duration(hours: 1))
        .toIso8601String(),
    'refreshTokenExpiresAtUtc': DateTime.now()
        .toUtc()
        .add(const Duration(days: 7))
        .toIso8601String(),
    'hasGoogleAccount': hasGoogleAccount,
    'hasPassword': hasPassword,
    'emailVerified': hasGoogleAccount,
  };
}

ResponseBody _loginSuccess({
  int userId = 1,
  bool hasGoogleAccount = true,
  bool hasPassword = false,
}) {
  return _reply(200, {
    'success': true,
    'data': _accountJson(
      userId: userId,
      hasGoogleAccount: hasGoogleAccount,
      hasPassword: hasPassword,
    ),
  });
}

ResponseBody _failure() {
  return _reply(200, {
    'success': false,
    'errorCode': 'TEST_AUTH_FAILURE',
    'message': 'Authentication failed.',
  });
}

ResponseBody _deleted() {
  return _reply(200, {
    'success': true,
    'data': {'deleted': true},
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final storage = AuthStorage.instance;
  final google = FakeGoogleSignInPlatform();

  late AuthProvider provider;
  late HttpClientAdapter originalAdapter;

  void respondWith(Future<ResponseBody> Function(RequestOptions) callback) {
    ApiClient.dio.httpClientAdapter = _Adapter(callback);
  }

  Future<void> seedPasswordAccount() async {
    final generation = await storage.beginSessionChange();

    await storage.saveSession(
      AuthResponse.fromJson(
        _accountJson(hasGoogleAccount: false, hasPassword: true),
      ),
      expectedGeneration: generation,
    );

    await provider.initialize();
  }

  setUpAll(() {
    GoogleSignInPlatform.instance = google;
  });

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({'client_id': 'test-client-id'});

    originalAdapter = ApiClient.dio.httpClientAdapter;

    await storage.beginSessionChange();

    google.onInit = null;
    google.onAuthenticate = null;
    google.onSignOut = null;
    google.onDisconnect = null;

    google.accountId = 'google-user-1';
    google.email = 'user1@example.test';
    google.idToken = 'fake-google-id-token';

    google.emitSignInEvent = true;
    google.emitSignOutEvent = true;
    google.lightweightResult = null;

    google.emitSignedOut();
    google.resetCalls();

    provider = AuthProvider();
  });

  tearDown(() async {
    provider.dispose();

    ApiClient.dio.httpClientAdapter = originalAdapter;

    await storage.beginSessionChange();

    google.emitSignedOut();
  });

  tearDownAll(() async {
    await google.dispose();
  });

  test('Google SDK initializes only once across two logins', () async {
    respondWith((request) async {
      expect(request.path, '/api/auth/google');
      return _loginSuccess();
    });

    final first = await provider.loginWithGoogle();
    final second = await provider.loginWithGoogle();

    expect(first.success, isTrue);
    expect(second.success, isTrue);

    expect(google.initCalls, 1);
    expect(google.authenticateCalls, 2);
    expect(google.signOutCalls, 2);
  });

  test('Google signOut runs before authenticate', () async {
    respondWith((request) async => _loginSuccess());

    await provider.loginWithGoogle();

    expect(google.calls, containsAllInOrder(['signOut', 'authenticate']));

    expect(google.lightweightAuthenticationCalls, 0);
  });

  test('Google login stores backend JWT instead of Google token', () async {
    respondWith((request) async {
      expect(request.path, '/api/auth/google');
      expect(request.method, 'POST');
      expect(request.data['idToken'], 'fake-google-id-token');

      return _loginSuccess();
    });

    final result = await provider.loginWithGoogle();

    expect(result.success, isTrue);
    expect(provider.isLoggedIn, isTrue);
    expect(provider.userId, 1);
    expect(provider.hasGoogleAccount, isTrue);

    expect(await storage.getAccessToken(), 'access-1');
    expect(await storage.getRefreshToken(), 'refresh-1');
    expect(await storage.getHasGoogleAccount(), isTrue);
  });

  test('Missing Google ID token prevents backend request', () async {
    google.idToken = null;

    var requests = 0;

    respondWith((request) async {
      requests++;
      return _loginSuccess();
    });

    await expectLater(provider.loginWithGoogle(), throwsA(isA<Exception>()));

    expect(requests, 0);
    expect(provider.isLoggedIn, isFalse);
    expect(await storage.getAccessToken(), isNull);
    expect(google.disconnectCalls, 0);
  });

  test('Rejected Google login does not establish session ownership', () async {
    respondWith((request) async {
      if (request.path == '/api/auth/google') {
        return _failure();
      }

      if (request.path == ApiConstants.loginEndpoint) {
        return _loginSuccess(hasGoogleAccount: true, hasPassword: true);
      }

      if (request.path == ApiConstants.deleteAccountEndpoint) {
        return _deleted();
      }

      throw StateError('Unexpected request: ${request.path}');
    });

    final rejected = await provider.loginWithGoogle();

    expect(rejected.success, isFalse);
    expect(provider.isLoggedIn, isFalse);

    await provider.login(email: 'user1@example.test', password: 'password');

    final deleted = await provider.deleteAccount(currentPassword: 'password');

    expect(deleted.success, isTrue);
    expect(google.disconnectCalls, 0);
    expect(provider.isLoggedIn, isFalse);
  });

  test('Successful Google linking updates provider and storage', () async {
    await seedPasswordAccount();

    expect(provider.hasGoogleAccount, isFalse);
    expect(provider.emailVerified, isFalse);

    respondWith((request) async {
      expect(request.path, '/api/auth/link-google');
      expect(request.method, 'POST');

      expect(request.headers['Authorization'], 'Bearer access-1');
      expect(request.data['idToken'], 'fake-google-id-token');
      expect(request.data['currentPassword'], 'password');

      return _reply(200, {
        'success': true,
        'data': {'linked': true},
      });
    });

    final result = await provider.linkGoogleAccount(
      currentPassword: 'password',
    );

    expect(result.success, isTrue);
    expect(provider.hasGoogleAccount, isTrue);
    expect(provider.emailVerified, isTrue);
    expect(provider.hasPassword, isTrue);

    expect(await storage.getHasGoogleAccount(), isTrue);
    expect(await storage.getEmailVerified(), isTrue);
    expect(await storage.getAccessToken(), 'access-1');
  });

  test('Rejected Google linking preserves existing account', () async {
    await seedPasswordAccount();

    respondWith((request) async {
      expect(request.path, '/api/auth/link-google');
      return _failure();
    });

    final result = await provider.linkGoogleAccount(
      currentPassword: 'wrong-password',
    );

    expect(result.success, isFalse);
    expect(provider.isLoggedIn, isTrue);
    expect(provider.userId, 1);
    expect(provider.hasGoogleAccount, isFalse);
    expect(provider.emailVerified, isFalse);

    expect(await storage.getHasGoogleAccount(), isFalse);
    expect(await storage.getAccessToken(), 'access-1');
    expect(google.disconnectCalls, 0);
  });

  test('Late Google authentication cannot replace a newer session', () async {
    final entered = Completer<void>();
    final release = Completer<AuthenticationResults>();

    var googleRequests = 0;

    google.onAuthenticate = () {
      entered.complete();
      return release.future;
    };

    respondWith((request) async {
      if (request.path == '/api/auth/google') {
        googleRequests++;
        return _loginSuccess();
      }

      if (request.path == ApiConstants.loginEndpoint) {
        return _loginSuccess(
          userId: 2,
          hasGoogleAccount: false,
          hasPassword: true,
        );
      }

      throw StateError('Unexpected request: ${request.path}');
    });

    final pending = provider.loginWithGoogle();

    final assertion = expectLater(pending, throwsA(isA<StateError>()));

    try {
      await entered.future.timeout(const Duration(seconds: 5));

      final newer = await provider.login(
        email: 'user2@example.test',
        password: 'password',
      );

      expect(newer.success, isTrue);
    } finally {
      if (!release.isCompleted) {
        release.complete(google.createResult());
      }
    }

    await assertion;

    expect(googleRequests, 0);
    expect(provider.isLoggedIn, isTrue);
    expect(provider.userId, 2);
    expect(provider.hasGoogleAccount, isFalse);
    expect(await storage.getAccessToken(), 'access-2');
    expect(await storage.getUserId(), 2);
  });

  Future<void> loginForDeletion({
    bool hasPassword = false,
    bool deletionSucceeds = true,
  }) async {
    respondWith((request) async {
      if (request.path == '/api/auth/google') {
        return _loginSuccess(hasPassword: hasPassword);
      }

      if (request.path == ApiConstants.deleteAccountEndpoint) {
        expect(request.method, 'DELETE');
        expect(request.headers['Authorization'], 'Bearer access-1');

        return deletionSucceeds ? _deleted() : _failure();
      }

      throw StateError('Unexpected request: ${request.path}');
    });

    final login = await provider.loginWithGoogle();

    expect(login.success, isTrue);
    expect(provider.isLoggedIn, isTrue);
    expect(provider.hasGoogleAccount, isTrue);

    google.resetCalls();
  }

  Future<void> expectDeletedAccount() async {
    expect(provider.isLoggedIn, isFalse);
    expect(provider.userId, isNull);
    expect(provider.hasGoogleAccount, isFalse);

    expect(await storage.getAccessToken(), isNull);
    expect(await storage.getRefreshToken(), isNull);
    expect(await storage.getUserId(), isNull);
    expect(await storage.getHasGoogleAccount(), isFalse);
  }

  test(
    'Successful Google account deletion disconnects owned session',
    () async {
      await loginForDeletion();

      final result = await provider.deleteAccount(verificationCode: '123456');

      expect(result.success, isTrue);
      expect(google.disconnectCalls, 1);
      expect(google.signOutCalls, 0);
      expect(google.lightweightAuthenticationCalls, 0);

      await expectDeletedAccount();
    },
  );

  test('Deleting a linked password account disconnects Google', () async {
    await seedPasswordAccount();

    respondWith((request) async {
      if (request.path == '/api/auth/link-google') {
        return _reply(200, {
          'success': true,
          'data': {'linked': true},
        });
      }

      if (request.path == ApiConstants.deleteAccountEndpoint) {
        expect(request.data['currentPassword'], 'password');
        return _deleted();
      }

      throw StateError('Unexpected request: ${request.path}');
    });

    final linked = await provider.linkGoogleAccount(
      currentPassword: 'password',
    );

    expect(linked.success, isTrue);
    expect(provider.hasGoogleAccount, isTrue);
    expect(provider.hasPassword, isTrue);

    google.resetCalls();

    final result = await provider.deleteAccount(currentPassword: 'password');

    expect(result.success, isTrue);
    expect(google.disconnectCalls, 1);
    expect(google.signOutCalls, 0);

    await expectDeletedAccount();
  });

  test('Rejected deletion preserves owned Google session', () async {
    await loginForDeletion(deletionSucceeds: false);

    final result = await provider.deleteAccount(verificationCode: '123456');

    expect(result.success, isFalse);
    expect(google.disconnectCalls, 0);
    expect(google.signOutCalls, 0);

    expect(provider.isLoggedIn, isTrue);
    expect(provider.hasGoogleAccount, isTrue);
    expect(await storage.getAccessToken(), 'access-1');

    // A subsequent successful deletion must still own the session.
    respondWith((request) async => _deleted());

    final retry = await provider.deleteAccount(verificationCode: '654321');

    expect(retry.success, isTrue);
    expect(google.disconnectCalls, 1);

    await expectDeletedAccount();
  });

  test('Password-only account deletion does not touch Google', () async {
    await seedPasswordAccount();

    respondWith((request) async => _deleted());

    final result = await provider.deleteAccount(currentPassword: 'password');

    expect(result.success, isTrue);
    expect(google.disconnectCalls, 0);
    expect(google.signOutCalls, 0);
    expect(google.authenticateCalls, 0);
    expect(google.lightweightAuthenticationCalls, 0);

    await expectDeletedAccount();
  });

  test('Different active Google account is not disconnected', () async {
    await loginForDeletion();

    google.emitAccount(
      google.createResult(
        userId: 'different-google-account',
        userEmail: 'other@example.test',
      ),
    );

    await Future<void>.delayed(Duration.zero);

    final result = await provider.deleteAccount(verificationCode: '123456');

    expect(result.success, isTrue);
    expect(google.disconnectCalls, 0);
    expect(google.signOutCalls, 0);

    await expectDeletedAccount();
  });

  test('Disconnect failure falls back to Google signOut', () async {
    await loginForDeletion();

    google.onDisconnect = () async {
      throw StateError('Simulated disconnect failure');
    };

    final result = await provider.deleteAccount(verificationCode: '123456');

    expect(result.success, isTrue);
    expect(google.disconnectCalls, 1);
    expect(google.signOutCalls, 1);

    expect(google.calls, orderedEquals(['disconnect', 'signOut']));

    await expectDeletedAccount();
  });

  test('Google cleanup failures do not undo successful deletion', () async {
    await loginForDeletion();

    google.onDisconnect = () async {
      throw StateError('Simulated disconnect failure');
    };

    google.onSignOut = () async {
      throw StateError('Simulated signOut failure');
    };

    final result = await provider.deleteAccount(verificationCode: '123456');

    expect(result.success, isTrue);
    expect(google.disconnectCalls, 1);
    expect(google.signOutCalls, 1);

    await expectDeletedAccount();
  });

  test('Google signOut event invalidates previous session ownership', () async {
    await loginForDeletion();

    google.emitSignedOut();

    await Future<void>.delayed(Duration.zero);

    // The same Google account reappears without backend authentication.
    google.emitAccount(google.createResult());

    await Future<void>.delayed(Duration.zero);

    final result = await provider.deleteAccount(verificationCode: '123456');

    expect(result.success, isTrue);
    expect(google.disconnectCalls, 0);
    expect(google.signOutCalls, 0);

    await expectDeletedAccount();
  });

  test('Google session without proven ownership is not disconnected', () async {
    google.emitSignInEvent = false;

    await loginForDeletion();

    final result = await provider.deleteAccount(verificationCode: '123456');

    expect(result.success, isTrue);
    expect(google.disconnectCalls, 0);
    expect(google.signOutCalls, 0);
    expect(google.lightweightAuthenticationCalls, 0);

    await expectDeletedAccount();
  });

  test('Google cleanup timeout preserves successful deletion', () async {
    await loginForDeletion();

    final entered = Completer<void>();
    final release = Completer<void>();
    final finished = Completer<void>();

    google.onDisconnect = () async {
      entered.complete();
      await release.future;
      finished.complete();
    };

    try {
      final pending = provider.deleteAccount(verificationCode: '123456');

      await entered.future.timeout(const Duration(seconds: 3));

      final result = await pending.timeout(const Duration(seconds: 8));

      expect(result.success, isTrue);
      expect(google.disconnectCalls, 1);
      expect(google.signOutCalls, 0);
      expect(finished.isCompleted, isFalse);

      await expectDeletedAccount();
    } finally {
      if (!release.isCompleted) {
        release.complete();
      }

      if (entered.isCompleted) {
        await finished.future;
        await Future<void>.delayed(Duration.zero);
      }
    }
  });

  test('Google timeout does not release SDK operation queue', () async {
    await loginForDeletion();

    final entered = Completer<void>();
    final release = Completer<void>();

    google.onDisconnect = () async {
      entered.complete();
      await release.future;
    };

    try {
      final deletion = provider.deleteAccount(verificationCode: '123456');

      await entered.future.timeout(const Duration(seconds: 3));

      expect(
        (await deletion.timeout(const Duration(seconds: 8))).success,
        isTrue,
      );

      respondWith((request) async => _loginSuccess(userId: 2));

      google.accountId = 'google-user-2';
      google.email = 'user2@example.test';

      final login = provider.loginWithGoogle();

      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(google.authenticateCalls, 0);

      release.complete();

      expect((await login.timeout(const Duration(seconds: 3))).success, isTrue);

      expect(google.authenticateCalls, 1);
      expect(provider.userId, 2);
      expect(await storage.getUserId(), 2);

      expect(
        google.calls,
        containsAllInOrder(['disconnect', 'signOut', 'authenticate']),
      );
    } finally {
      if (!release.isCompleted) {
        release.complete();
      }
    }
  });

  test('New Checkrix session prevents stale Google fallback', () async {
    await loginForDeletion();

    final entered = Completer<void>();
    final release = Completer<void>();

    google.onDisconnect = () async {
      entered.complete();
      await release.future;
      throw StateError('Disconnect failed');
    };

    respondWith((request) async {
      if (request.path == ApiConstants.deleteAccountEndpoint) {
        return _deleted();
      }

      if (request.path == ApiConstants.loginEndpoint) {
        return _loginSuccess(
          userId: 2,
          hasGoogleAccount: false,
          hasPassword: true,
        );
      }

      throw StateError('Unexpected request: ${request.path}');
    });

    final deletion = provider.deleteAccount(verificationCode: '123456');

    try {
      await entered.future.timeout(const Duration(seconds: 3));

      final login = await provider.login(
        email: 'user2@example.test',
        password: 'password',
      );

      expect(login.success, isTrue);
    } finally {
      if (!release.isCompleted) {
        release.complete();
      }
    }

    await deletion;

    expect(google.disconnectCalls, 1);
    expect(google.signOutCalls, 0);
    expect(provider.userId, 2);
    expect(await storage.getUserId(), 2);
    expect(await storage.getAccessToken(), 'access-2');
  });

  test('Different Google account prevents disconnect fallback', () async {
    await loginForDeletion();

    google.onDisconnect = () async {
      google.emitAccount(
        google.createResult(
          userId: 'google-user-2',
          userEmail: 'user2@example.test',
        ),
      );

      await Future<void>.delayed(Duration.zero);

      throw StateError('Disconnect failed');
    };

    final result = await provider.deleteAccount(verificationCode: '123456');

    expect(result.success, isTrue);
    expect(google.disconnectCalls, 1);
    expect(google.signOutCalls, 0);

    await expectDeletedAccount();
  });

  test('Unowned account deletion bypasses busy Google queue', () async {
    await loginForDeletion();

    final entered = Completer<void>();
    final release = Completer<void>();
    final finished = Completer<void>();

    google.onDisconnect = () async {
      entered.complete();
      await release.future;
      finished.complete();
    };

    final firstDeletion = provider.deleteAccount(verificationCode: '123456');

    try {
      await entered.future.timeout(const Duration(seconds: 3));

      respondWith((request) async {
        if (request.path == ApiConstants.loginEndpoint) {
          return _loginSuccess(
            userId: 2,
            hasGoogleAccount: false,
            hasPassword: true,
          );
        }

        if (request.path == ApiConstants.deleteAccountEndpoint) {
          return _deleted();
        }

        throw StateError('Unexpected request: ${request.path}');
      });

      final login = await provider.login(
        email: 'user2@example.test',
        password: 'password',
      );

      expect(login.success, isTrue);

      final secondDeletion = await provider
          .deleteAccount(currentPassword: 'password')
          .timeout(const Duration(seconds: 3));

      expect(secondDeletion.success, isTrue);
      expect(finished.isCompleted, isFalse);
      expect(google.disconnectCalls, 1);

      await expectDeletedAccount();
    } finally {
      if (!release.isCompleted) {
        release.complete();
      }

      await firstDeletion;
      await Future<void>.delayed(Duration.zero);
    }
  });

  test('Delayed Google cleanup preserves newer password session', () async {
    await loginForDeletion();

    final entered = Completer<void>();
    final release = Completer<void>();

    google.onDisconnect = () async {
      entered.complete();
      await release.future;
    };

    final deletion = provider.deleteAccount(verificationCode: '123456');

    try {
      await entered.future.timeout(const Duration(seconds: 3));

      respondWith(
        (request) async => _loginSuccess(
          userId: 2,
          hasGoogleAccount: false,
          hasPassword: true,
        ),
      );

      final login = await provider.login(
        email: 'user2@example.test',
        password: 'password',
      );

      expect(login.success, isTrue);
    } finally {
      if (!release.isCompleted) {
        release.complete();
      }
    }

    await deletion;

    expect(provider.isLoggedIn, isTrue);
    expect(provider.userId, 2);
    expect(provider.hasGoogleAccount, isFalse);
    expect(await storage.getAccessToken(), 'access-2');
    expect(await storage.getRefreshToken(), 'refresh-2');
    expect(await storage.getHasGoogleAccount(), isFalse);
  });
}
