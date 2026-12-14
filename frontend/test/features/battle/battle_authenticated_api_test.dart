import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/core/network/api_client.dart';
import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/battle/models/battle.dart';
import 'package:daily_chess_puzzle/features/battle/services/battle_api_service.dart';
import 'package:daily_chess_puzzle/features/battle/services/battle_endpoints.dart';

import '../../helpers/feature_api_test_harness.dart';
import '../../helpers/feature_auth_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FeatureApiTestHarness harness;
  late BattleApiService api;

  setUp(() async {
    harness = FeatureApiTestHarness();
    await harness.resetSession();
    await signInFeatureTest();
    api = BattleApiService(dio: harness.dio);
  });

  tearDown(() async {
    harness.dispose();
    await AuthStorage.instance.beginSessionChange();
  });

  test('no active match is a valid successful response', () async {
    harness.adapter.success(null);

    final result = await api.getActive();
    final request = harness.adapter.lastRequest;

    expect(request.method, 'GET');
    expect(request.path, BattleEndpoints.active);
    expect(request.headers['Authorization'], 'Bearer feature-test-token');
    expect(
      request.extra[ApiClient.sessionGenerationKey],
      AuthStorage.instance.sessionGeneration,
    );

    expect(result.success, isTrue);
    expect(result.data, isNull);
  });

  test('empty matchmaking queue is valid', () async {
    harness.adapter.success(null);

    final result = await api.getQueue();

    expect(result.success, isTrue);
    expect(result.data, isNull);
    expect(harness.adapter.lastRequest.path, BattleEndpoints.queue);
  });

  test('unsupported duration is rejected before HTTP', () {
    expect(() => api.enqueue(durationSeconds: 60), throwsArgumentError);

    expect(harness.adapter.requests, isEmpty);
  });

  test('queue request sends selected duration', () async {
    harness.adapter.failure(409, 'BATTLE_QUEUE_CONFLICT');

    final result = await api.enqueue(durationSeconds: 300);

    expect(harness.adapter.lastRequest.method, 'POST');
    expect(harness.adapter.lastRequest.path, BattleEndpoints.queue);
    expect(harness.adapter.lastRequest.data, {'durationSeconds': 300});

    expect(result.success, isFalse);
    expect(result.data, isNull);
  });

  test('action preserves operation identity and player version', () async {
    harness.adapter.failure(409, 'BATTLE_PLAYER_STATE_CONFLICT');

    const action = BattleActionRequest(
      operationId: 'operation-1',
      version: 7,
      puzzleId: 42,
      puzzlePosition: 2,
      currentMoveIndex: 3,
      action: BattleActionType.move,
      move: 'e2e4',
    );

    final result = await api.applyAction(matchId: 'match-1', request: action);

    expect(harness.adapter.lastRequest.method, 'POST');
    expect(
      harness.adapter.lastRequest.path,
      BattleEndpoints.actions('match-1'),
    );
    expect(harness.adapter.lastRequest.data, action.toJson());

    expect(result.errorCode, 'BATTLE_PLAYER_STATE_CONFLICT');
    expect(result.data, isNull);
  });

  test('required match response cannot be null', () async {
    harness.adapter.success(null);

    await expectLater(api.getMatch(matchId: 'match-1'), throwsFormatException);
  });

  test('invalid success flag is rejected', () async {
    harness.adapter.response = {'success': 'true', 'data': null};

    await expectLater(api.getActive(), throwsFormatException);
  });

  test('old account response is rejected after account switch', () async {
    harness.adapter.success(null);

    harness.adapter.beforeResponse = () async {
      await signInFeatureTest(userId: 2, token: 'second-account-token');
    };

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

    expect(api.isCurrentSession, isFalse);
    expect(harness.adapter.requests, hasLength(1));
  });
}
