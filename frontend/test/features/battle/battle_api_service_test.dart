import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/battle/models/battle.dart';
import 'package:daily_chess_puzzle/features/battle/services/battle_api_service.dart';

import '../../helpers/feature_api_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FeatureApiTestHarness harness;
  late BattleApiService api;

  setUp(() async {
    harness = FeatureApiTestHarness();
    await harness.resetSession();
    api = BattleApiService(dio: harness.dio);
  });

  tearDown(() async {
    harness.dispose();
    await AuthStorage.instance.beginSessionChange();
  });

  test('service captures authentication generation', () {
    expect(api.sessionGeneration, AuthStorage.instance.sessionGeneration);
    expect(api.isCurrentSession, isTrue);
  });

  test('guest cannot access active match', () async {
    await expectLater(
      api.getActive(),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'AUTH_SESSION_EXPIRED',
        ),
      ),
    );

    expect(harness.adapter.requests, isEmpty);
  });

  test('guest cannot enter matchmaking queue', () async {
    await expectLater(
      api.enqueue(durationSeconds: 180),
      throwsA(isA<StateError>()),
    );

    expect(harness.adapter.requests, isEmpty);
  });

  test('guest cannot accept invitation', () async {
    await expectLater(
      api.acceptInvitation(invitationId: 'invitation-1'),
      throwsA(isA<StateError>()),
    );

    expect(harness.adapter.requests, isEmpty);
  });

  test('guest cannot submit Battle action', () async {
    await expectLater(
      api.applyAction(
        matchId: 'match-1',
        request: const BattleActionRequest(
          operationId: 'operation-1',
          version: 3,
          puzzleId: 42,
          puzzlePosition: 1,
          currentMoveIndex: 2,
          action: BattleActionType.move,
          move: 'e2e4',
        ),
      ),
      throwsA(isA<StateError>()),
    );

    expect(harness.adapter.requests, isEmpty);
  });

  test('old service rejects requests after session change', () async {
    await AuthStorage.instance.beginSessionChange();

    expect(api.isCurrentSession, isFalse);

    await expectLater(
      api.getActive(),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'AUTH_SESSION_CHANGED',
        ),
      ),
    );

    expect(harness.adapter.requests, isEmpty);
  });
}
