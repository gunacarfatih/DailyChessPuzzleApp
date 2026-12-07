import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/auth/models/auth_response.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final storage = AuthStorage.instance;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    AuthStorage.onSessionExpired = null;
    await storage.beginSessionChange();
  });
  tearDown(() async {
    AuthStorage.onSessionExpired = null;
    await storage.beginSessionChange();
  });
  test('stale writes and expiry cannot affect new account', () async {
    final old = storage.sessionGeneration;
    final current = await storage.beginSessionChange();
    final response = AuthResponse(
      userId: 2,
      username: 'new',
      email: 'new@example.test',
      accessToken: 'new-token',
      refreshToken: 'new-refresh',
      expiresAtUtc: DateTime.now().toUtc(),
    );
    await storage.saveSession(response, expectedGeneration: current);
    await expectLater(
      storage.saveSession(response, expectedGeneration: old),
      throwsStateError,
    );
    await storage.expireSession(old);
    expect(await storage.getAccessToken(), 'new-token');
    expect(await storage.getUserId(), 2);
  });

  AuthResponse account(int userId, bool linked) {
    return AuthResponse(
      userId: userId,
      username: 'user$userId',
      email: 'user$userId@example.test',
      accessToken: 'token-$userId',
      refreshToken: 'refresh-$userId',
      expiresAtUtc: DateTime.now().toUtc(),
      hasGoogleAccount: linked,
    );
  }

  test('Google account flag is persisted', () async {
    await storage.saveSession(
      account(1, true),
      expectedGeneration: storage.sessionGeneration,
    );

    expect(await storage.getHasGoogleAccount(), isTrue);
  });

  test('Stale refresh preserves Google account flag', () async {
    final generation = storage.sessionGeneration;

    await storage.saveSession(account(1, true), expectedGeneration: generation);

    await storage.saveSession(
      account(1, false),
      expectedGeneration: generation,
    );

    expect(await storage.getHasGoogleAccount(), isTrue);
  });

  test('Google account flag does not leak between users', () async {
    final generation = storage.sessionGeneration;

    await storage.saveSession(account(1, true), expectedGeneration: generation);

    await storage.saveSession(
      account(2, false),
      expectedGeneration: generation,
    );

    expect(await storage.getUserId(), 2);
    expect(await storage.getHasGoogleAccount(), isFalse);
  });

  test('Clearing session removes Google account flag', () async {
    final generation = storage.sessionGeneration;

    await storage.saveSession(account(1, true), expectedGeneration: generation);

    await storage.clearSession(expectedGeneration: generation);

    expect(await storage.getHasGoogleAccount(), isFalse);
    expect(await storage.getUserId(), isNull);
  });

  test('Google linking updates stored account flag', () async {
    final generation = storage.sessionGeneration;

    await storage.saveSession(
      account(1, false),
      expectedGeneration: generation,
    );

    await storage.updateHasGoogleAccount(true, expectedGeneration: generation);

    expect(await storage.getHasGoogleAccount(), isTrue);
  });

  test('Stale Google linking cannot modify new session', () async {
    final old = storage.sessionGeneration;
    final current = await storage.beginSessionChange();

    await storage.saveSession(account(2, false), expectedGeneration: current);

    await expectLater(
      storage.updateHasGoogleAccount(true, expectedGeneration: old),
      throwsStateError,
    );

    expect(await storage.getUserId(), 2);
    expect(await storage.getHasGoogleAccount(), isFalse);
  });
}
