import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:daily_chess_puzzle/features/battle/models/battle.dart';
import 'package:daily_chess_puzzle/features/battle/models/battle_recovery_record.dart';
import 'package:daily_chess_puzzle/features/battle/services/battle_recovery_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const storage = BattleRecoveryStorage();

  const action = BattleActionRequest(
    operationId: '00000000-0000-4000-8000-000000000001',
    version: 7,
    puzzleId: 42,
    puzzlePosition: 2,
    currentMoveIndex: 3,
    action: BattleActionType.move,
    move: 'e2e4',
  );

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('missing record returns null', () async {
    expect(await storage.read('owner-a'), isNull);
  });

  test('match identity survives storage round trip', () async {
    await storage.save(
      'owner-a',
      const BattleRecoveryRecord(matchId: 'match-a'),
    );

    final restored = await storage.read('owner-a');

    expect(restored!.matchId, 'match-a');
    expect(restored.hasPendingAction, isFalse);
  });

  test('pending operation preserves exact retry payload', () async {
    await storage.save(
      'owner-a',
      const BattleRecoveryRecord(matchId: 'match-a', pendingAction: action),
    );

    final restored = await storage.read('owner-a');

    expect(restored!.hasPendingAction, isTrue);
    expect(restored.pendingAction!.toJson(), action.toJson());
    expect(restored.pendingAction!.operationId, action.operationId);
  });

  test('successful action can clear pending operation', () async {
    await storage.save(
      'owner-a',
      const BattleRecoveryRecord(matchId: 'match-a', pendingAction: action),
    );

    await storage.save(
      'owner-a',
      const BattleRecoveryRecord(matchId: 'match-a'),
    );

    final restored = await storage.read('owner-a');

    expect(restored!.matchId, 'match-a');
    expect(restored.pendingAction, isNull);
  });

  test('account records remain isolated', () async {
    await storage.save(
      'owner-a',
      const BattleRecoveryRecord(matchId: 'match-a'),
    );

    await storage.save(
      'owner-b',
      const BattleRecoveryRecord(matchId: 'match-b'),
    );

    await storage.clear('owner-a');

    expect(await storage.read('owner-a'), isNull);
    expect((await storage.read('owner-b'))!.matchId, 'match-b');
  });

  test('empty owner key is rejected', () async {
    await expectLater(storage.read(' '), throwsArgumentError);
  });

  test('empty match identity is rejected', () {
    expect(
      () =>
          BattleRecoveryRecord.fromJson({'matchId': '', 'pendingAction': null}),
      throwsFormatException,
    );
  });

  test('corrupt JSON is rejected', () async {
    const secure = FlutterSecureStorage();

    await secure.write(
      key: 'checkrix_battle_recovery_owner-a',
      value: '{invalid-json',
    );

    await expectLater(storage.read('owner-a'), throwsFormatException);
  });
}
