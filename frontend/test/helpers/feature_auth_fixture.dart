import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/auth/models/auth_response.dart';

Future<void> signInFeatureTest({
  int userId = 1,
  String token = 'feature-test-token',
}) async {
  final storage = AuthStorage.instance;
  final generation = await storage.beginSessionChange();

  await storage.saveSession(
    AuthResponse(
      userId: userId,
      username: 'test-user-$userId',
      email: 'user$userId@example.test',
      accessToken: token,
      refreshToken: 'refresh-$token',
      expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
    ),
    expectedGeneration: generation,
  );
}
