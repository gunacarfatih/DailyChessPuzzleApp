import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';
import 'package:daily_chess_puzzle/features/practice/models/practice_action_request.dart';
import 'package:daily_chess_puzzle/features/practice/models/practice_enums.dart';
import 'package:daily_chess_puzzle/features/practice/models/practice_start_request.dart';
import 'package:daily_chess_puzzle/features/practice/services/practice_api_service.dart';
import 'package:daily_chess_puzzle/features/practice/services/practice_endpoints.dart';

import '../../helpers/feature_api_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FeatureApiTestHarness harness;
  late PracticeApiService api;

  setUp(() async {
    harness = FeatureApiTestHarness();
    await harness.resetSession();
    api = PracticeApiService(dio: harness.dio);
  });

  tearDown(() async {
    harness.dispose();
    await AuthStorage.instance.beginSessionChange();
  });

  test('start sends selected practice filters', () async {
    harness.adapter.failure(409, 'PRACTICE_CONFLICT');

    final filters = PracticeStartRequest(
      difficulty: PracticeDifficulty.hard,
      themes: ['fork', 'pin'],
    );

    final result = await api.start(clientId: 'client-1', request: filters);

    final request = harness.adapter.lastRequest;

    expect(request.method, 'POST');
    expect(request.path, PracticeEndpoints.start);
    expect(request.queryParameters['clientId'], 'client-1');
    expect(request.data, filters.toJson());
    expect(result.success, isFalse);
    expect(result.data, isNull);
  });

  for (final action in PracticeActionType.values) {
    test('${action.name} sends the complete action contract', () async {
      harness.adapter.failure(409, 'PRACTICE_CONFLICT');

      final actionRequest = PracticeActionRequest(
        operationId: 'operation-1',
        version: 4,
        puzzleId: 42,
        action: action,
        move: action.name == 'move' ? 'e2e4' : null,
      );

      final result = await api.applyAction(
        sessionId: 'session-1',
        clientId: 'client-1',
        request: actionRequest,
      );

      expect(harness.adapter.lastRequest.method, 'POST');
      expect(harness.adapter.lastRequest.data, actionRequest.toJson());
      expect(result.success, isFalse);
      expect(result.errorCode, 'PRACTICE_CONFLICT');
    });
  }

  test('getSession sends correct identity', () async {
    harness.adapter.failure(404, 'PRACTICE_SESSION_NOT_FOUND');

    final result = await api.getSession(
      sessionId: 'session-1',
      clientId: 'client-1',
    );

    expect(harness.adapter.lastRequest.method, 'GET');
    expect(
      harness.adapter.lastRequest.path,
      PracticeEndpoints.session('session-1'),
    );

    expect(result.errorCode, 'PRACTICE_SESSION_NOT_FOUND');
  });

  test('successful response without data is rejected', () async {
    harness.adapter.success(null);

    await expectLater(
      api.getSession(sessionId: 'session-1', clientId: 'client-1'),
      throwsFormatException,
    );
  });

  test('HTTP failure cannot become successful envelope', () async {
    harness.adapter.statusCode = 409;
    harness.adapter.response = {
      'success': true,
      'data': {'unexpected': true},
    };

    final result = await api.getSession(
      sessionId: 'session-1',
      clientId: 'client-1',
    );

    expect(result.success, isFalse);
    expect(result.data, isNull);
  });

  test('response from previous session is rejected', () async {
    harness.adapter.failure(404, 'PRACTICE_SESSION_NOT_FOUND');

    harness.adapter.beforeResponse = () async {
      await AuthStorage.instance.beginSessionChange();
    };

    await expectLater(
      api.getSession(sessionId: 'session-1', clientId: 'client-1'),
      throwsA(anything),
    );

    expect(harness.adapter.requests, hasLength(1));
  });
}
