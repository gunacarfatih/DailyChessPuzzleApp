import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/shared/widgets/game_puzzle_board.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';

const initialFen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

Future<void> mountBoard(
  WidgetTester tester, {
  bool enabled = true,
  List<String> playedMoves = const [],
  String? hintMove,
  double size = 320,
  bool? correct,
  bool solved = false,
  bool keep = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Center(
          child: SizedBox.square(
            dimension: size,
            child: GamePuzzleBoard(
              fen: initialFen,
              moveCorrect: correct,
              puzzleSolved: solved,
              keepSolved: keep,
              playedMoves: playedMoves,
              enabled: enabled,
              hintMove: hintMove,
              onMove: (_) async => true,
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'marks only final success, clears mistakes and keeps practice solved',
    (tester) async {
      await mountBoard(tester, correct: true);
      expect(find.byIcon(Icons.check), findsNothing);
      await mountBoard(tester, correct: false);
      expect(find.byIcon(Icons.close), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byIcon(Icons.close), findsNothing);
      await mountBoard(tester, solved: true);
      expect(find.byIcon(Icons.check), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byIcon(Icons.check), findsNothing);
      await mountBoard(tester);
      await mountBoard(tester, solved: true, keep: true);
      await tester.pump(const Duration(seconds: 2));
      expect(find.byIcon(Icons.check), findsOneWidget);
      await mountBoard(tester);
      expect(find.byIcon(Icons.check), findsNothing);
    },
  );

  testWidgets('board renders valid initial FEN', (tester) async {
    await mountBoard(tester);

    expect(find.byType(GamePuzzleBoard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('board renders legal move history', (tester) async {
    await mountBoard(tester, playedMoves: ['e2e4', 'e7e5', 'g1f3']);

    expect(find.byType(GamePuzzleBoard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('disabled board absorbs pointer input', (tester) async {
    await mountBoard(tester, enabled: false);

    final absorbers = tester.widgetList<AbsorbPointer>(
      find.descendant(
        of: find.byType(GamePuzzleBoard),
        matching: find.byType(AbsorbPointer),
      ),
    );

    expect(absorbers.any((widget) => widget.absorbing), isTrue);
  });

  testWidgets('board renders within small mobile layout', (tester) async {
    await mountBoard(tester, size: 240);

    expect(
      tester.getSize(find.byType(GamePuzzleBoard)).width,
      lessThanOrEqualTo(240),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('board accepts updated move history', (tester) async {
    await mountBoard(tester);

    await mountBoard(tester, playedMoves: ['e2e4']);

    expect(find.byType(GamePuzzleBoard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('board renders optional hint safely', (tester) async {
    await mountBoard(tester, hintMove: 'e2e4');

    expect(find.byType(GamePuzzleBoard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
