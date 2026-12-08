import 'dart:convert';
import 'dart:typed_data';

import 'package:daily_chess_puzzle/features/puzzle/services/puzzle_api_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _PuzzleAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  Map<String, dynamic> responseData = {};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    return ResponseBody.fromString(
      jsonEncode({'success': true, 'status': 200, 'data': responseData}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Dio dio;
  late _PuzzleAdapter adapter;
  late PuzzleApiService service;

  const operationId = '12345678-1234-4234-8234-123456789012';

  setUp(() {
    adapter = _PuzzleAdapter();

    dio = Dio(BaseOptions(baseUrl: 'https://example.test'));

    dio.httpClientAdapter = adapter;
    service = PuzzleApiService(dio: dio);
  });

  tearDown(() {
    dio.close(force: true);
  });

  test('daily hint sends session and expected move index', () async {
    adapter.responseData = {
      'currentMoveIndex': 1,
      'hintCount': 1,
      'usedHint': true,
      'canUseHint': false,
      'hintFromSquare': 'e7',
      'hintToSquare': 'e5',
      'remainingScore': 425,
    };

    final response = await service.usePuzzleHint(
      sessionId: 42,
      clientId: 'test-client',
      expectedMoveIndex: 1,
      operationId: operationId,
    );

    final request = adapter.requests.single;

    expect(request.method, 'POST');
    expect(request.uri.path, '/api/puzzle/hint');

    expect(request.queryParameters, {
      'sessionId': 42,
      'clientId': 'test-client',
      'expectedMoveIndex': 1,
      'operationId': operationId,
    });

    expect(response.success, isTrue);
    expect(response.data!.hintCount, 1);
    expect(response.data!.canUseHint, isFalse);
    expect(response.data!.hintFromSquare, 'e7');
    expect(response.data!.hintToSquare, 'e5');
    expect(response.data!.remainingScore, 425);
  });

  test('bonus hint sends expected move index and operation id', () async {
    adapter.responseData = {
      'currentMoveIndex': 3,
      'hintCount': 2,
      'usedHint': true,
      'canUseHint': false,
      'hintFromSquare': 'b8',
      'hintToSquare': 'c6',
      'remainingScore': 250,
    };

    final response = await service.useBonusHint(
      expectedMoveIndex: 3,
      operationId: operationId,
    );

    final request = adapter.requests.single;

    expect(request.method, 'POST');
    expect(request.uri.path, '/api/puzzle/bonus/hint');

    expect(request.queryParameters, {
      'expectedMoveIndex': 3,
      'operationId': operationId,
    });

    expect(response.success, isTrue);
    expect(response.data!.hintCount, 2);
    expect(response.data!.hintFromSquare, 'b8');
    expect(response.data!.hintToSquare, 'c6');
    expect(response.data!.remainingScore, 250);
  });

  test('daily status uses GET and preserves zero score', () async {
    adapter.responseData = {
      'sessionId': 42,
      'puzzleId': 9001,
      'isCompleted': true,
      'isSolved': false,
      'isScoreDepleted': true,
      'canUseHint': false,
      'remainingScore': 0,
      'score': 0,
    };

    final response = await service.getSessionStatus(
      sessionId: 42,
      clientId: 'test-client',
    );

    final request = adapter.requests.single;

    expect(request.method, 'GET');
    expect(request.uri.path, '/api/puzzle/session/42/status');

    expect(request.queryParameters, {'clientId': 'test-client'});

    expect(response.success, isTrue);
    expect(response.data!.sessionId, 42);
    expect(response.data!.isCompleted, isTrue);
    expect(response.data!.isSolved, isFalse);
    expect(response.data!.isScoreDepleted, isTrue);
    expect(response.data!.remainingScore, 0);
    expect(response.data!.score, 0);
  });

  test('daily move sends expected index and operation id', () async {
    adapter.responseData = {
      'playedMoves': ['e2e4', 'e7e5', 'g1f3'],
      'currentMoveIndex': 3,
      'hintCount': 1,
      'usedHint': true,
      'canUseHint': true,
      'remainingScore': 300,
    };

    final response = await service.submitPuzzleMove(
      sessionId: 42,
      uci: 'e7e5',
      clientId: 'test-client',
      expectedMoveIndex: 1,
      operationId: operationId,
    );

    final request = adapter.requests.single;

    expect(request.method, 'POST');
    expect(request.uri.path, '/api/puzzle/move');

    expect(request.data, {
      'sessionId': 42,
      'uci': 'e7e5',
      'clientId': 'test-client',
      'expectedMoveIndex': 1,
      'operationId': operationId,
    });

    expect(response.success, isTrue);
    expect(response.data!.currentMoveIndex, 3);
    expect(response.data!.hintCount, 1);
    expect(response.data!.canUseHint, isTrue);
  });

  test('bonus move sends expected index and operation id', () async {
    adapter.responseData = {
      'currentMoveIndex': 2,
      'hintCount': 1,
      'usedHint': true,
      'canUseHint': true,
      'remainingScore': 350,
    };

    final response = await service.submitBonusMove(
      uci: 'e2e4',
      expectedMoveIndex: 0,
      operationId: operationId,
    );

    final request = adapter.requests.single;

    expect(request.method, 'POST');
    expect(request.uri.path, '/api/puzzle/bonus/move');

    expect(request.data, {
      'uci': 'e2e4',
      'expectedMoveIndex': 0,
      'operationId': operationId,
    });

    expect(response.success, isTrue);
    expect(response.data!.currentMoveIndex, 2);
    expect(response.data!.canUseHint, isTrue);
  });

  test('daily hint omits optional operation id when absent', () async {
    await service.usePuzzleHint(
      sessionId: 42,
      clientId: 'test-client',
      expectedMoveIndex: 1,
    );

    final request = adapter.requests.single;

    expect(request.queryParameters.containsKey('operationId'), isFalse);
  });

  test('bonus hint omits optional operation id when absent', () async {
    await service.useBonusHint(expectedMoveIndex: 0);

    final request = adapter.requests.single;

    expect(request.queryParameters.containsKey('operationId'), isFalse);
  });

  test('bonus status preserves depletion independently of expiry', () async {
    adapter.responseData = {
      'isEligible': true,
      'isCompleted': true,
      'isExpired': false,
      'isScoreDepleted': true,
      'remainingSeconds': 45,
      'remainingScore': 0,
      'score': 0,
    };

    final response = await service.getBonusPuzzle();

    final request = adapter.requests.single;

    expect(request.method, 'GET');
    expect(request.uri.path, '/api/puzzle/bonus');

    expect(response.success, isTrue);
    expect(response.data!.isCompleted, isTrue);
    expect(response.data!.isExpired, isFalse);
    expect(response.data!.isScoreDepleted, isTrue);
    expect(response.data!.remainingScore, 0);
    expect(response.data!.score, 0);
  });
}
