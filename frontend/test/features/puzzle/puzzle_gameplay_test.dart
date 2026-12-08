import 'package:daily_chess_puzzle/providers/leaderboard_provider.dart';
import 'package:daily_chess_puzzle/providers/profile_provider.dart';
import 'package:daily_chess_puzzle/features/puzzle/models/bonus_puzzle.dart';

import 'dart:async';

import 'package:chessground/chessground.dart';
import 'package:daily_chess_puzzle/core/models/api_response.dart';
import 'package:daily_chess_puzzle/features/puzzle/models/puzzle.dart';
import 'package:daily_chess_puzzle/features/puzzle/models/puzzle_action_result.dart';
import 'package:daily_chess_puzzle/features/puzzle/models/puzzle_session.dart';
import 'package:daily_chess_puzzle/features/puzzle/screens/puzzle_page.dart';
import 'package:daily_chess_puzzle/features/puzzle/services/puzzle_api_service.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';
import 'package:daily_chess_puzzle/providers/auth_provider.dart';
import 'package:dartchess/dartchess.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestLeaderboardProvider extends LeaderboardProvider {
  @override
  Future<void> refreshAllKnownLeaderboards({String? country}) async {}

  @override
  Future<void> refreshLeaderboard({
    String? country,
    String period = 'all',
  }) async {}

  @override
  Future<void> loadLeaderboard({
    String? country,
    String period = 'all',
    bool forceRefresh = false,
  }) async {}
}

class _TestProfileProvider extends ProfileProvider {
  @override
  Future<void> refreshAfterPuzzleCompletion() async {}

  @override
  Future<void> refresh({bool forceRefresh = false}) async {}

  @override
  Future<void> refreshHistory() async {}
}

class _Guest extends AuthProvider {
  @override
  Future<void> initialize() async {}
}

class _Game extends PuzzleApiService {
  int statusRequests = 0;

  PuzzleSession? statusResponse;

  @override
  Future<ApiResponse<PuzzleSession>> getSessionStatus({
    required int sessionId,
    required String clientId,
  }) async {
    statusRequests++;

    final response = statusResponse;

    if (response == null) {
      return const ApiResponse<PuzzleSession>(success: false);
    }

    return ApiResponse<PuzzleSession>(success: true, data: response);
  }

  final resets = <int>[];
  final operationIds = <String?>[];
  Completer<void>? pendingReset;

  @override
  Future<void> resetDailySession({
    required int sessionId,
    required String clientId,
  }) async {
    resets.add(sessionId);
    await pendingReset?.future;
  }

  final replies = <Completer<ApiResponse<PuzzleActionResult>>>[];
  @override
  Future<ApiResponse<Puzzle>> getTodayPuzzle({
    required String clientId,
  }) async => const ApiResponse(
    success: true,
    data: Puzzle(id: 1, difficulty: 'easy', isSolved: false),
  );
  @override
  Future<ApiResponse<PuzzleSession>> startPuzzleSession({
    required String clientId,
  }) async => ApiResponse(
    success: true,
    data: PuzzleSession.fromJson({
      'sessionId': 1,
      'puzzleId': 1,
      'fen': 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
      'playedMoves': ['e2e4'],
      'currentMoveIndex': 1,
      'hintCount': 0,
      'canUseHint': true,
      'isScoreDepleted': false,
      'remainingScore': 1000,
    }),
  );
  @override
  Future<ApiResponse<PuzzleActionResult>> submitPuzzleMove({
    required int sessionId,
    required String uci,
    required String clientId,
    required int expectedMoveIndex,
    String? operationId,
  }) {
    final reply = Completer<ApiResponse<PuzzleActionResult>>();
    operationIds.add(operationId);
    replies.add(reply);
    return reply.future;
  }
}

class _HintGame extends _Game {
  final hintMoveIndices = <int>[];
  int hintCount = 0;

  @override
  Future<ApiResponse<PuzzleActionResult>> usePuzzleHint({
    required int sessionId,
    required String clientId,
    required int expectedMoveIndex,
    String? operationId,
  }) async {
    hintMoveIndices.add(expectedMoveIndex);
    hintCount++;

    final from = expectedMoveIndex == 1 ? 'e7' : 'b8';
    final to = expectedMoveIndex == 1 ? 'e5' : 'c6';

    return ApiResponse(
      success: true,
      data: PuzzleActionResult.fromJson({
        'currentMoveIndex': expectedMoveIndex,
        'hintSquare': from,
        'hintFromSquare': from,
        'hintToSquare': to,
        'usedHint': true,
        'hintCount': hintCount,
        'canUseHint': false,
        'isScoreDepleted': false,
        'remainingScore': 400,
      }),
    );
  }
}

class _Member extends _Guest {
  @override
  bool get isLoggedIn => true;
  @override
  int get userId => 1;
}

class _BonusGame extends _Game {
  final bonusHintMoveIndices = <int>[];

  BonusPuzzle? bonusStatusResponse;
  int bonusStatusRequests = 0;

  @override
  Future<ApiResponse<PuzzleActionResult>> useBonusHint({
    required int expectedMoveIndex,
    String? operationId,
  }) async {
    bonusHintMoveIndices.add(expectedMoveIndex);

    return ApiResponse(
      success: true,
      data: PuzzleActionResult.fromJson({
        'currentMoveIndex': expectedMoveIndex,
        'usedHint': true,
        'hintCount': bonusHintMoveIndices.length,
        'canUseHint': false,
        'hintFromSquare': 'e2',
        'hintToSquare': 'e4',
        'remainingScore': 400,
        'isScoreDepleted': false,
      }),
    );
  }

  _BonusGame({
    this.fen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
  });
  final String fen;
  @override
  Future<ApiResponse<Puzzle>> getTodayPuzzle({
    required String clientId,
  }) async => const ApiResponse(
    success: true,
    data: Puzzle(
      id: 1,
      difficulty: 'easy',
      isSolved: true,
      hasRecordedAttempt: true,
    ),
  );
  @override
  Future<ApiResponse<BonusPuzzle>> getBonusPuzzle() async => _bonusStatus();

  ApiResponse<BonusPuzzle> _bonusStatus() {
    bonusStatusRequests++;
    return ApiResponse(
      success: true,
      data:
          bonusStatusResponse ??
          BonusPuzzle(
            isEligible: true,
            isCompleted: false,
            isExpired: false,
            startedAtUtc: DateTime.utc(2026),
            remainingSeconds: 120,
            canUseHint: true,
            hintCount: 0,
            remainingScore: 1000,
            fen: fen,
            playedMoves: const [],
          ),
    );
  }

  @override
  Future<ApiResponse<PuzzleActionResult>> submitBonusMove({
    required String uci,
    required int expectedMoveIndex,
    String? operationId,
  }) {
    final reply = Completer<ApiResponse<PuzzleActionResult>>();
    replies.add(reply);
    return reply.future;
  }
}

void main() {
  // RESPONSIVE_TEST_MATRIX
  for (final (size, scale) in <(Size, double)>[
    (const Size(320, 640), 1.0),
    (const Size(360, 800), 1.5),
    (const Size(390, 844), 2.0),
    (const Size(844, 390), 1.0),
    (const Size(800, 1024), 1.0),
  ]) {
    testWidgets('Responsive layout ${size.width}x${size.height} scale=$scale', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      SharedPreferences.setMockInitialValues({'client_id': 'responsive-test'});

      final game = _Game();

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => _Guest(),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiProvider(
              providers: [
                ChangeNotifierProvider<LeaderboardProvider>(
                  create: (_) => _TestLeaderboardProvider(),
                ),
                ChangeNotifierProvider<ProfileProvider>(
                  create: (_) => _TestProfileProvider(),
                ),
              ],
              child: PuzzlePage(puzzleApiService: game),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(tester.element(find.byType(PuzzlePage)));

      expect(tester.takeException(), isNull);

      final start = find.text(l10n.startPuzzle);

      expect(start, findsOneWidget);
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.pumpAndSettle();

      final board = find.byType(Chessboard);

      expect(board, findsOneWidget);

      final boardSize = tester.getSize(board);

      expect(boardSize.width, greaterThan(0));
      expect(boardSize.width, lessThanOrEqualTo(size.width));

      expect(boardSize.width, closeTo(boardSize.height, 1));

      expect(tester.takeException(), isNull);

      final hint = find.text(l10n.getHint);

      expect(hint, findsOneWidget);
      await tester.ensureVisible(hint);
      await tester.pump();

      expect(hint.hitTestable(), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());

      expect(tester.takeException(), isNull);
    });
  }

  Future<AppLocalizations> openGame(
    WidgetTester tester,
    AuthProvider account,
    _Game game,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'client_id': 'test-client'});
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: account,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MultiProvider(
            providers: [
              ChangeNotifierProvider<LeaderboardProvider>(
                create: (_) => _TestLeaderboardProvider(),
              ),
              ChangeNotifierProvider<ProfileProvider>(
                create: (_) => _TestProfileProvider(),
              ),
            ],
            child: PuzzlePage(puzzleApiService: game),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return AppLocalizations.of(tester.element(find.byType(PuzzlePage)));
  }

  testWidgets('Hint can be requested only once for the current move', (
    tester,
  ) async {
    final game = _HintGame();
    final l10n = await openGame(tester, _Guest(), game);

    await tester.tap(find.text(l10n.startPuzzle));
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.getHint));
    await tester.pumpAndSettle();

    expect(game.hintMoveIndices, [1]);
    expect(game.hintCount, 1);
    expect(find.text(l10n.hintUsed), findsWidgets);

    await tester.tap(find.byType(Chessboard));
    await tester.pump();

    expect(game.hintMoveIndices, [1]);
    expect(game.hintCount, 1);
    expect(find.text(l10n.hintUsed), findsWidgets);

    await tester.tap(find.byTooltip(l10n.refreshPuzzle));
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.startPuzzle));
    await tester.pumpAndSettle();

    expect(find.text(l10n.getHint), findsOneWidget);
    expect(find.text(l10n.hintUsed), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('First scored attempt hides refresh before and after start', (
    tester,
  ) async {
    final l10n = await openGame(tester, _Member(), _Game());
    expect(find.byTooltip(l10n.refreshPuzzle), findsNothing);
    await tester.tap(find.text(l10n.startPuzzle));
    await tester.pumpAndSettle();
    expect(find.byTooltip(l10n.refreshPuzzle), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Guest reset waits for confirmation, disables duplicates and permits retry',
    (tester) async {
      final game = _Game();
      final l10n = await openGame(tester, _Guest(), game);
      await tester.tap(find.text(l10n.startPuzzle));
      await tester.pumpAndSettle();
      game.pendingReset = Completer<void>();
      final refresh = find.byWidgetPredicate(
        (widget) =>
            widget is IconButton && widget.tooltip == l10n.refreshPuzzle,
      );
      await tester.tap(refresh);
      await tester.pump();
      expect(game.resets, [1]);
      expect(tester.widget<IconButton>(refresh).onPressed, isNull);
      game.pendingReset!.completeError(StateError('offline'));
      await tester.pump();
      expect(find.byType(Chessboard), findsOneWidget);
      expect(tester.widget<IconButton>(refresh).onPressed, isNotNull);
      game.pendingReset = null;
      await tester.tap(refresh);
      await tester.pumpAndSettle();
      expect(game.resets, [1, 1]);
      expect(find.text(l10n.startPuzzle), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Returning guest ignores the previous pending move response', (
    tester,
  ) async {
    final game = _Game();
    final l10n = await openGame(tester, _Guest(), game);
    await tester.tap(find.text(l10n.startPuzzle));
    await tester.pumpAndSettle();
    tester.widget<Chessboard>(find.byType(Chessboard)).onMove!(
      NormalMove.fromUci('a7a6'),
    );
    await tester.pump();
    final page = tester.state<PuzzlePageState>(find.byType(PuzzlePage));
    page.leavePuzzleTab();
    final returning = page.refreshPuzzle();
    await tester.pumpAndSettle();
    await returning;
    game.replies.single.complete(
      ApiResponse(
        success: true,
        data: PuzzleActionResult.fromJson({
          'playedMoves': ['e2e4'],
          'wrongMoves': 1,
        }),
      ),
    );
    await tester.pump();
    expect(find.text(l10n.startPuzzle), findsOneWidget);
    expect(find.text(l10n.wrongMoveRetry), findsNothing);
  });

  testWidgets(
    'Bonus expiry takes precedence over a wrong move and return restores daily entry',
    (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'client_id': 'member'});
      final game = _BonusGame();
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => _Member(),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiProvider(
              providers: [
                ChangeNotifierProvider<LeaderboardProvider>(
                  create: (_) => _TestLeaderboardProvider(),
                ),
                ChangeNotifierProvider<ProfileProvider>(
                  create: (_) => _TestProfileProvider(),
                ),
              ],
              child: PuzzlePage(puzzleApiService: game),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(tester.element(find.byType(PuzzlePage)));
      expect(find.byTooltip(l10n.refreshPuzzle), findsOneWidget);
      await tester.tap(find.byIcon(Icons.bolt).last);
      await tester.pumpAndSettle();
      expect(find.byTooltip(l10n.refreshPuzzle), findsNothing);
      expect(find.text(l10n.playingWhite), findsOneWidget);
      tester.widget<Chessboard>(find.byType(Chessboard)).onMove!(
        NormalMove.fromUci('e2e4'),
      );
      await tester.pump();
      game.replies.single.complete(
        ApiResponse(
          success: true,
          data: PuzzleActionResult.fromJson({
            'isExpired': true,
            'playedMoves': [],
          }),
        ),
      );
      await tester.pump();
      expect(find.text(l10n.bonusExpiredTitle), findsOneWidget);
      expect(find.text(l10n.wrongMoveRetry), findsNothing);
      await tester.tap(find.byTooltip(l10n.returnToDailyPuzzle));
      await tester.pumpAndSettle();
      expect(find.text(l10n.solveAgain), findsOneWidget);
    },
  );

  testWidgets(
    'Daily move previews, rolls back once, then accepts the correct line',
    (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'client_id': 'test-client'});
      final game = _Game();
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => _Guest(),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiProvider(
              providers: [
                ChangeNotifierProvider<LeaderboardProvider>(
                  create: (_) => _TestLeaderboardProvider(),
                ),
                ChangeNotifierProvider<ProfileProvider>(
                  create: (_) => _TestProfileProvider(),
                ),
              ],
              child: PuzzlePage(puzzleApiService: game),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(tester.element(find.byType(PuzzlePage)));
      await tester.tap(find.text(l10n.startPuzzle));
      await tester.pumpAndSettle();
      final board = find.byType(Chessboard);
      final rect = tester.getRect(board);
      final beforeTick = tester.widget<Chessboard>(board);
      await tester.pump(const Duration(seconds: 1));
      expect(identical(beforeTick, tester.widget<Chessboard>(board)), isTrue);
      expect(find.text(l10n.playingBlack), findsOneWidget);
      void play(String move) =>
          tester.widget<Chessboard>(board).onMove!(NormalMove.fromUci(move));
      final controller = beforeTick.controller;
      final confirmed = controller.fen;
      play('a7a6');
      expect(controller.fen, isNot(confirmed));
      expect(controller.pieces[Square.a6]?.role, Role.pawn);
      play('e7e5');
      await tester.pump();
      expect(find.text(l10n.checkingMove), findsOneWidget);
      game.replies.single.complete(
        ApiResponse(
          success: true,
          data: PuzzleActionResult.fromJson({
            'playedMoves': ['e2e4'],
            'wrongMoves': 1,
          }),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump();
      expect(tester.getRect(board), rect);
      final wrongMoveMessage = find.text(l10n.wrongMove.toUpperCase());

      expect(wrongMoveMessage, findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(controller.pieces[Square.a6]?.role, Role.pawn);

      expect(
        tester.getRect(wrongMoveMessage).top,
        greaterThanOrEqualTo(rect.bottom),
      );
      play('e7e5');
      expect(game.replies, hasLength(1));
      await tester.pump(const Duration(milliseconds: 200));
      expect(controller.fen, confirmed);
      play('e7e5');
      await tester.pump(const Duration(milliseconds: 150));
      expect(game.replies, hasLength(1));
      play('e7e5');
      await tester.pump();

      expect(wrongMoveMessage, findsNothing);
      expect(game.replies.length, 2);

      game.replies.last.complete(
        ApiResponse(
          success: true,
          data: PuzzleActionResult.fromJson({
            'playedMoves': ['e2e4', 'e7e5', 'g1f3'],
            'wrongMoves': 1,
          }),
        ),
      );
      await tester.pump();
      expect(find.text(l10n.waitForOpponent), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(find.text(l10n.yourTurnFindMove), findsWidgets);
      expect(find.text('1'), findsOneWidget);
      expect(controller.pieces[Square.f3]?.role, Role.knight);
      expect(controller.game.sideToMove, Side.black);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final (label, fen, uci, destination, role) in [
    (
      'capture',
      '4k3/8/8/3n4/4P3/8/8/4K3 w - - 0 1',
      'e4d5',
      Square.d5,
      Role.pawn,
    ),
    (
      'en passant',
      '4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 2',
      'e5d6',
      Square.d6,
      Role.pawn,
    ),
    (
      'castling',
      '4k3/8/8/8/8/8/8/4K2R w K - 0 1',
      'e1h1',
      Square.g1,
      Role.king,
    ),
    (
      'promotion',
      '4k3/P7/8/8/8/8/8/4K3 w - - 0 1',
      'a7a8q',
      Square.a8,
      Role.queen,
    ),
  ]) {
    testWidgets('Rejected bonus $label restores the whole position', (
      tester,
    ) async {
      final game = _BonusGame(fen: fen);
      final l10n = await openGame(tester, _Member(), game);
      await tester.tap(find.byIcon(Icons.bolt).last);
      await tester.pumpAndSettle();
      final board = tester.widget<Chessboard>(find.byType(Chessboard));
      final confirmed = board.controller.fen;
      final move = NormalMove.fromUci(uci);
      board.onMove!(move);
      await tester.pump(const Duration(seconds: 1));
      expect(board.controller.pieces[destination]?.role, role);
      expect(find.text(l10n.wrongMove.toUpperCase()), findsNothing);
      game.replies.single.complete(
        ApiResponse(
          success: true,
          data: PuzzleActionResult.fromJson({
            'playedMoves': [],
            'wrongMoves': 1,
          }),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text(l10n.wrongMove.toUpperCase()), findsOneWidget);
      final highlight = find.byWidgetPredicate(
        (w) =>
            w is ColoredBox &&
            w.color == const Color(0xFFD32F2F).withValues(alpha: 0.55),
      );
      final rect = tester.getRect(find.byType(Chessboard));
      final size = rect.width / 8;
      expect(
        tester.getRect(highlight).center,
        rect.topLeft +
            Offset(
              (destination.file + .5) * size,
              (7.5 - destination.rank) * size,
            ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(board.controller.fen, confirmed);
      expect(board.controller.game.sideToMove, Side.white);
      board.onMove!(move);
      expect(game.replies, hasLength(1));
      await tester.pump(const Duration(milliseconds: 150));
      board.onMove!(move);
      expect(game.replies, hasLength(2));
      await tester.pumpWidget(const SizedBox());
      game.replies.last.completeError(StateError('closed'));
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });
  }

  for (final reset in [true, false]) {
    testWidgets('Invalidating a highlighted move is safe (reset=$reset)', (
      tester,
    ) async {
      final game = _Game();
      final l10n = await openGame(tester, _Guest(), game);
      await tester.tap(find.text(l10n.startPuzzle));
      await tester.pumpAndSettle();
      tester.widget<Chessboard>(find.byType(Chessboard)).onMove!(
        NormalMove.fromUci('a7a6'),
      );
      await tester.pump(const Duration(milliseconds: 150));
      game.replies.single.complete(
        ApiResponse(
          success: true,
          data: PuzzleActionResult.fromJson({
            'playedMoves': ['e2e4'],
            'wrongMoves': 1,
          }),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text(l10n.wrongMove.toUpperCase()), findsOneWidget);
      if (reset) {
        tester
            .state<PuzzlePageState>(find.byType(PuzzlePage))
            .resetPuzzleForAccountChange();
        await tester.pumpAndSettle();
        expect(find.text(l10n.startPuzzle), findsOneWidget);
      } else {
        await tester.pumpWidget(const SizedBox());
      }
      await tester.pump(const Duration(seconds: 2));
      expect(find.text(l10n.wrongMove.toUpperCase()), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Timeout retries the operation id and API errors restore without a penalty',
    (tester) async {
      final game = _Game();
      final l10n = await openGame(tester, _Guest(), game);
      await tester.tap(find.text(l10n.startPuzzle));
      await tester.pumpAndSettle();
      final board = tester.widget<Chessboard>(find.byType(Chessboard));
      final confirmed = board.controller.fen;
      board.onMove!(NormalMove.fromUci('a7a6'));
      await tester.pump();
      game.replies.single.completeError(
        DioException(
          requestOptions: RequestOptions(path: '/move'),
          type: DioExceptionType.receiveTimeout,
        ),
      );
      await tester.pump();
      expect(game.operationIds.first, isNotNull);
      expect(game.operationIds, [
        game.operationIds.first,
        game.operationIds.first,
      ]);
      expect(board.controller.fen, isNot(confirmed));
      game.replies.last.complete(
        const ApiResponse(success: false, errorCode: 'ANIMATION_IN_PROGRESS'),
      );
      await tester.pump();
      expect(board.controller.fen, confirmed);
      expect(find.text(l10n.wrongMove.toUpperCase()), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 150));
    },
  );

  testWidgets('Daily score depletion prevents further moves', (tester) async {
    final game = _Game();
    final l10n = await openGame(tester, _Guest(), game);

    await tester.tap(find.text(l10n.startPuzzle));
    await tester.pumpAndSettle();

    final board = tester.widget<Chessboard>(find.byType(Chessboard));

    board.onMove!(NormalMove.fromUci('a7a6'));
    await tester.pump();

    expect(game.replies, hasLength(1));

    game.replies.single.complete(
      ApiResponse(
        success: true,
        data: PuzzleActionResult.fromJson({
          'playedMoves': ['e2e4'],
          'currentMoveIndex': 1,
          'wrongMoves': 5,
          'hintCount': 0,
          'canUseHint': false,
          'isScoreDepleted': true,
          'isCompleted': true,
          'isSolved': false,
          'remainingScore': 0,
          'score': 0,
        }),
      ),
    );

    await tester.pumpAndSettle();

    final closedBoard = find.byType(Chessboard);

    if (closedBoard.evaluate().isNotEmpty) {
      tester
          .widget<Chessboard>(closedBoard)
          .onMove
          ?.call(NormalMove.fromUci('e7e5'));
    }

    await tester.pump();

    expect(game.replies, hasLength(1));
    expect(find.text(l10n.getHint), findsNothing);
    expect(find.text(l10n.scoreDepleted), findsWidgets);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Daily status polling closes a depleted idle session', (
    tester,
  ) async {
    final game = _Game();
    final l10n = await openGame(tester, _Guest(), game);

    await tester.tap(find.text(l10n.startPuzzle));
    await tester.pumpAndSettle();

    game.statusResponse = PuzzleSession.fromJson({
      'sessionId': 1,
      'puzzleId': 1,
      'fen': 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
      'playedMoves': ['e2e4'],
      'currentMoveIndex': 1,
      'wrongMoves': 0,
      'hintCount': 0,
      'canUseHint': false,
      'isScoreDepleted': true,
      'isCompleted': true,
      'isSolved': false,
      'remainingScore': 0,
      'score': 0,
    });

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    expect(game.statusRequests, greaterThan(0));
    expect(game.replies, isEmpty);
    expect(find.text(l10n.scoreDepleted), findsWidgets);
    expect(find.text(l10n.getHint), findsNothing);

    final requestCount = game.statusRequests;

    await tester.pump(const Duration(seconds: 10));
    await tester.pump();

    expect(game.statusRequests, requestCount);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Wrong move preserves used hint and correct move renews availability',
    (tester) async {
      final game = _HintGame();
      final l10n = await openGame(tester, _Guest(), game);

      await tester.tap(find.text(l10n.startPuzzle));
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.getHint));
      await tester.pumpAndSettle();

      expect(game.hintMoveIndices, [1]);
      expect(find.byKey(const ValueKey('puzzle-hint-arrow')), findsOneWidget);
      expect(find.text(l10n.hintUsed), findsWidgets);

      void play(String uci) {
        tester.widget<Chessboard>(find.byType(Chessboard)).onMove!(
          NormalMove.fromUci(uci),
        );
      }

      play('a7a6');
      await tester.pump();

      game.replies.single.complete(
        ApiResponse(
          success: true,
          data: PuzzleActionResult.fromJson({
            'playedMoves': ['e2e4'],
            'currentMoveIndex': 1,
            'wrongMoves': 1,
            'usedHint': true,
            'hintCount': 1,
            'canUseHint': false,
            'hintFromSquare': 'e7',
            'hintToSquare': 'e5',
            'remainingScore': 350,
          }),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();

      expect(game.hintMoveIndices, [1]);
      expect(find.byKey(const ValueKey('puzzle-hint-arrow')), findsOneWidget);
      expect(find.text(l10n.hintUsed), findsWidgets);

      play('e7e5');
      await tester.pump();

      expect(game.replies, hasLength(2));

      game.replies.last.complete(
        ApiResponse(
          success: true,
          data: PuzzleActionResult.fromJson({
            'playedMoves': ['e2e4', 'e7e5', 'g1f3'],
            'currentMoveIndex': 3,
            'wrongMoves': 1,
            'usedHint': true,
            'hintCount': 1,
            'canUseHint': true,
            'remainingScore': 300,
          }),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(find.text(l10n.getHint), findsOneWidget);
      expect(find.byKey(const ValueKey('puzzle-hint-arrow')), findsNothing);

      await tester.tap(find.text(l10n.getHint));
      await tester.pumpAndSettle();

      expect(game.hintMoveIndices, [1, 3]);
      expect(find.byKey(const ValueKey('puzzle-hint-arrow')), findsOneWidget);
      expect(game.hintCount, 2);
      expect(find.text(l10n.hintUsed), findsWidgets);

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Bonus score depletion closes session before time expires', (
    tester,
  ) async {
    final game = _BonusGame();
    final l10n = await openGame(tester, _Member(), game);

    await tester.tap(find.byIcon(Icons.bolt).last);
    await tester.pumpAndSettle();

    final board = tester.widget<Chessboard>(find.byType(Chessboard));

    board.onMove!(NormalMove.fromUci('e2e4'));
    await tester.pump();

    expect(game.replies, hasLength(1));

    game.replies.single.complete(
      ApiResponse(
        success: true,
        data: PuzzleActionResult.fromJson({
          'playedMoves': [],
          'currentMoveIndex': 0,
          'wrongMoves': 5,
          'hintCount': 0,
          'canUseHint': false,
          'isScoreDepleted': true,
          'isCompleted': true,
          'isSolved': false,
          'isExpired': false,
          'remainingScore': 0,
          'score': 0,
        }),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text(l10n.scoreDepleted), findsWidgets);
    expect(find.text(l10n.bonusExpiredTitle), findsNothing);
    expect(find.text(l10n.getHint), findsNothing);

    final closedBoard = find.byType(Chessboard);

    if (closedBoard.evaluate().isNotEmpty) {
      tester
          .widget<Chessboard>(closedBoard)
          .onMove
          ?.call(NormalMove.fromUci('d2d4'));
    }

    await tester.pump();

    expect(game.replies, hasLength(1));

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Daily hint arrow uses black orientation and survives board touch',
    (tester) async {
      final game = _HintGame();
      final l10n = await openGame(tester, _Guest(), game);

      await tester.tap(find.text(l10n.startPuzzle));
      await tester.pumpAndSettle();

      final arrow = find.byKey(const ValueKey('puzzle-hint-arrow'));

      expect(arrow, findsNothing);

      final board = tester.widget<Chessboard>(find.byType(Chessboard));

      final originalFen = board.controller.fen;

      await tester.tap(find.text(l10n.getHint));
      await tester.pumpAndSettle();

      expect(arrow, findsOneWidget);

      final dynamic painter = tester.widget<CustomPaint>(arrow).painter;

      expect(painter.from, 'e7');
      expect(painter.to, 'e5');
      expect(painter.orientation, Side.black);

      expect(
        find.ancestor(of: arrow, matching: find.byType(IgnorePointer)),
        findsWidgets,
      );

      expect(board.controller.fen, originalFen);

      await tester.tap(find.byType(Chessboard));
      await tester.pump();

      expect(arrow, findsOneWidget);
      expect(game.hintMoveIndices, [1]);
      expect(board.controller.fen, originalFen);

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Bonus hint arrow uses white orientation without moving a piece',
    (tester) async {
      final game = _BonusGame();
      final l10n = await openGame(tester, _Member(), game);

      await tester.tap(find.byIcon(Icons.bolt).last);
      await tester.pumpAndSettle();

      final board = tester.widget<Chessboard>(find.byType(Chessboard));

      final originalFen = board.controller.fen;

      await tester.tap(find.text(l10n.getHint));
      await tester.pumpAndSettle();

      final arrow = find.byKey(const ValueKey('puzzle-hint-arrow'));

      expect(arrow, findsOneWidget);

      final dynamic painter = tester.widget<CustomPaint>(arrow).painter;

      expect(painter.from, 'e2');
      expect(painter.to, 'e4');
      expect(painter.orientation, Side.white);

      expect(game.bonusHintMoveIndices, [0]);
      expect(board.controller.fen, originalFen);
      expect(find.text(l10n.hintUsed), findsWidgets);

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Bonus polling closes an idle depleted session', (tester) async {
    final game = _BonusGame();
    final l10n = await openGame(tester, _Member(), game);

    await tester.tap(find.byIcon(Icons.bolt).last);
    await tester.pumpAndSettle();

    final initialRequests = game.bonusStatusRequests;

    game.bonusStatusResponse = BonusPuzzle.fromJson({
      'isEligible': true,
      'isCompleted': true,
      'isExpired': false,
      'isScoreDepleted': true,
      'startedAtUtc': '2026-01-01T00:00:00Z',
      'currentMoveIndex': 0,
      'wrongMoves': 0,
      'hintCount': 0,
      'canUseHint': false,
      'remainingSeconds': 90,
      'remainingScore': 0,
      'score': 0,
    });

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    expect(game.bonusStatusRequests, greaterThan(initialRequests));

    expect(game.replies, isEmpty);
    expect(find.text(l10n.scoreDepleted), findsWidgets);
    expect(find.text(l10n.bonusExpiredTitle), findsNothing);

    final finalRequests = game.bonusStatusRequests;

    await tester.pump(const Duration(seconds: 10));
    await tester.pump();

    expect(game.bonusStatusRequests, finalRequests);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Daily polling restores server hint without requesting another hint',
    (tester) async {
      final game = _HintGame();
      final l10n = await openGame(tester, _Guest(), game);

      await tester.tap(find.text(l10n.startPuzzle));
      await tester.pumpAndSettle();

      game.statusResponse = PuzzleSession.fromJson({
        'sessionId': 1,
        'puzzleId': 1,
        'fen': 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
        'playedMoves': ['e2e4'],
        'currentMoveIndex': 1,
        'wrongMoves': 0,
        'usedHint': true,
        'hintCount': 1,
        'canUseHint': false,
        'hintFromSquare': 'e7',
        'hintToSquare': 'e5',
        'remainingScore': 400,
        'isScoreDepleted': false,
      });

      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      expect(game.statusRequests, greaterThan(0));
      expect(game.hintMoveIndices, isEmpty);
      expect(find.text(l10n.hintUsed), findsWidgets);

      expect(find.byKey(const ValueKey('puzzle-hint-arrow')), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Daily polling ignores older server progress', (tester) async {
    final game = _HintGame();
    final l10n = await openGame(tester, _Guest(), game);

    await tester.tap(find.text(l10n.startPuzzle));
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.getHint));
    await tester.pumpAndSettle();

    expect(game.hintMoveIndices, [1]);

    game.statusResponse = PuzzleSession.fromJson({
      'sessionId': 1,
      'puzzleId': 1,
      'fen': 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
      'playedMoves': ['e2e4'],
      'currentMoveIndex': 1,
      'wrongMoves': 0,
      'usedHint': false,
      'hintCount': 0,
      'canUseHint': true,
      'remainingScore': 900,
      'isScoreDepleted': false,
    });

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    expect(game.statusRequests, greaterThan(0));
    expect(game.hintMoveIndices, [1]);
    expect(find.text(l10n.hintUsed), findsWidgets);

    expect(find.byKey(const ValueKey('puzzle-hint-arrow')), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });
}
