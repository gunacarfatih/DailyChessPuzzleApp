import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:daily_chess_puzzle/features/practice/models/practice_start_request.dart';
import 'package:daily_chess_puzzle/features/practice/services/practice_session_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const storage = PracticeSessionStorage();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('missing recovery record returns null', () async {
    expect(await storage.read('owner-a'), isNull);
  });

  test('session identity survives storage round trip', () async {
    await storage.save(
      'owner-a',
      PracticeRecoveryRecord(sessionId: 'session-a'),
    );

    final restored = await storage.read('owner-a');

    expect(restored!.sessionId, 'session-a');
  });

  test('pending start preserves selected themes', () async {
    final request = PracticeStartRequest(themes: ['fork', 'pin']);

    await storage.save(
      'owner-a',
      PracticeRecoveryRecord(startRequest: request),
    );

    final restored = await storage.read('owner-a');

    expect(restored!.sessionId, isNull);
    expect(restored.startRequest!.toJson(), request.toJson());
  });

  test('account recovery records are isolated', () async {
    await storage.save(
      'owner-a',
      PracticeRecoveryRecord(sessionId: 'session-a'),
    );

    await storage.save(
      'owner-b',
      PracticeRecoveryRecord(sessionId: 'session-b'),
    );

    expect((await storage.read('owner-a'))!.sessionId, 'session-a');
    expect((await storage.read('owner-b'))!.sessionId, 'session-b');

    await storage.clear('owner-a');

    expect(await storage.read('owner-a'), isNull);
    expect(await storage.read('owner-b'), isNotNull);
  });

  test('corrupt recovery record is rejected', () async {
    const secure = FlutterSecureStorage();

    await secure.write(
      key: 'checkrix_practice_recovery_owner-a',
      value: '{invalid-json',
    );

    await expectLater(storage.read('owner-a'), throwsFormatException);
  });
}
