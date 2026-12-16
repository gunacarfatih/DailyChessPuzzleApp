import 'package:flutter/material.dart';

import '../../../shared/widgets/game_puzzle_board.dart';
import '../models/rush_puzzle.dart';

class RushBoard extends StatelessWidget {
  const RushBoard({
    super.key,
    required this.puzzle,
    required this.enabled,
    required this.onMove,
    this.moveCorrect,
    this.puzzleSolved = false,
    this.feedbackVersion,
    this.correctLabel,
    this.wrongLabel,
  });

  final RushPuzzle puzzle;
  final bool? moveCorrect;
  final bool puzzleSolved;
  final int? feedbackVersion;
  final String? correctLabel;
  final String? wrongLabel;
  final bool enabled;
  final Future<bool> Function(String move) onMove;

  @override
  Widget build(BuildContext context) {
    return GamePuzzleBoard(
      fen: puzzle.fen,
      playedMoves: puzzle.playedMoves,
      enabled: enabled,
      onMove: onMove,
      enhancedFeedback: true,
      moveCorrect: moveCorrect,
      puzzleSolved: puzzleSolved,
      feedbackVersion: feedbackVersion,
      correctLabel: correctLabel,
      wrongLabel: wrongLabel,
    );
  }
}
