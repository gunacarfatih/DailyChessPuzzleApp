import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/core/network/api_client.dart';
import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/rush/models/rush_move_request.dart';
import 'package:daily_chess_puzzle/features/rush/services/rush_api_service.dart';
import 'package:daily_chess_puzzle/features/rush/services/rush_endpoints.dart';

import '../../helpers/feature_api_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FeatureApiTestHarness harness;
  late RushApiService api;

  setUp(() async {
    harness = FeatureApiTestHarness();
    await harness.resetSession();
    api = RushApiService(dio: harness.dio);
  });

  tearDown(() async {
    harness.dispose();
    await AuthStorage.instance.beginSessionChange();
  });

  test('start sends duration and client identity', () async {
    harness.adapter.failure(409, 'RUSH_ALREADY_ACTIVE');

    final result = await api.start(durationSeconds: 180, clientId: 'client-1');

    final request = harness.adapter.lastRequest;

    expect(request.method, 'POST');
    expect(request.path, RushEndpoints.start);
    expect(request.data, {'durationSeconds': 180});
    expect(request.queryParameters['clientId'], 'client-1');
    expect(
      request.extra[ApiClient.sessionGenerationKey],
      AuthStorage.instance.sessionGeneration,
    );

    expect(result.success, isFalse);
    expect(result.errorCode, 'RUSH_ALREADY_ACTIVE');
    expect(result.data, isNull);
  });

  test('move preserves operation identity and version', () async {
    harness.adapter.failure(409, 'RUSH_VERSION_CONFLICT');

    const move = RushMoveRequest(
      operationId: 'operation-1',
      puzzleId: 42,
      version: 5,
      move: 'e2e4',
    );

    final result = await api.submitMove(
      sessionId: 'session-1',
      clientId: 'client-1',
      request: move,
    );

    final request = harness.adapter.lastRequest;

    expect(request.method, 'POST');
    expect(request.path, RushEndpoints.move('session-1'));
    expect(request.data, move.toJson());
    expect(result.errorCode, 'RUSH_VERSION_CONFLICT');
  });

  test('leaderboard parses successful response', () async {
    harness.adapter.success({
      'durationSeconds': 300,
      'period': 'weekly',
      'countryCode': 'TR',
      'entries': [],
      'currentUser': null,
    });

    final result = await api.getLeaderboard(
      durationSeconds: 300,
      period: 'weekly',
      country: 'TR',
      limit: 25,
    );

    final request = harness.adapter.lastRequest;

    expect(request.method, 'GET');
    expect(request.path, RushEndpoints.leaderboard);
    expect(request.queryParameters, {
      'durationSeconds': 300,
      'period': 'weekly',
      'country': 'TR',
      'limit': 25,
    });

    expect(result.success, isTrue);
    expect(result.data!.durationSeconds, 300);
    expect(result.data!.entries, isEmpty);
  });

  test('optional country is omitted', () async {
    harness.adapter.success({
      'durationSeconds': 180,
      'period': 'alltime',
      'entries': [],
    });

    await api.getLeaderboard();

    expect(
      harness.adapter.lastRequest.queryParameters.containsKey('country'),
      isFalse,
    );
  });

  test('malformed envelope is rejected', () async {
    harness.adapter.response = ['invalid'];

    await expectLater(api.getLeaderboard(), throwsFormatException);
  });

  test('old service cannot request after session change', () async {
    await AuthStorage.instance.beginSessionChange();

    await expectLater(api.getLeaderboard(), throwsA(anything));

    expect(harness.adapter.requests, isEmpty);
  });
}
