import 'package:uuid/uuid.dart';

import '../models/offline_practice_puzzle.dart';
import '../models/offline_practice_attempt.dart';
import '../models/practice_enums.dart';
import '../models/practice_puzzle.dart';
import '../repositories/offline_practice_repository.dart';

class OfflinePracticeEngine {
  OfflinePracticeEngine(
    this.repository, {
    required this.ownerKey,
    this.difficulty,
    this.packId,
    List<String> themes = const [],
  }) : themes = List.unmodifiable(themes) {
    if (ownerKey.isEmpty) throw ArgumentError('Owner required');
  }
  final OfflinePracticeRepository repository;
  final String ownerKey;
  final PracticeDifficulty? difficulty;
  final String? packId;
  final List<String> themes;
  final String sessionId = const Uuid().v4();
  List<int>? _pool;
  int _cursor = 0;

  int get puzzleNumber => _cursor;
  int get totalPuzzles => _pool?.length ?? 0;
  final Set<int> _hinted = {};
  OfflinePracticePuzzle? _puzzle;
  PracticePuzzleOutcome? _outcome;
  int _index = 1, _wrong = 0, _correct = 0;
  bool _busy = false, _finished = false;
  late DateTime _started;
  late String _attemptId;
  final Stopwatch _clock = Stopwatch();
  bool get finished => _finished;
  PracticePuzzle? get puzzle {
    final p = _puzzle;
    if (p == null) return null;
    return PracticePuzzle(
      puzzleId: p.puzzleId,
      fen: p.fen,
      rating: p.rating,
      playedMoves: List.unmodifiable(p.moves.take(_index)),
      currentMoveIndex: _index,
      wrongMoves: _wrong,
      hintCount: _hinted.length,
      outcome: _outcome,
    );
  }

  Future<T> _exclusive<T>(Future<T> Function() action) async {
    if (_busy) throw StateError('Action in progress');
    _busy = true;
    try {
      return await action();
    } finally {
      _busy = false;
    }
  }

  Future<bool> nextPuzzle() => _exclusive(() async {
    if (_finished || (_puzzle != null && _outcome == null)) {
      throw StateError('Cannot advance');
    }
    final pool = _pool ??= await repository.candidatePuzzleIds(
      difficulty: difficulty,
      themes: themes,
      packId: packId,
    );

    OfflinePracticePuzzle? next;

    while (_cursor < pool.length) {
      next = await repository.loadPuzzle(pool[_cursor]);
      _cursor++;

      if (next != null) break;
    }
    if (next == null) {
      _finished = true;
      return false;
    }
    _puzzle = next;

    _index = 1;
    _wrong = 0;
    _correct = 0;
    _hinted.clear();
    _outcome = null;
    _attemptId = const Uuid().v4();
    _started = DateTime.now().toUtc();
    _clock
      ..reset()
      ..start();
    return true;
  });
  OfflinePracticePuzzle _playable() {
    if (_finished || _puzzle == null || _outcome != null) {
      throw StateError('No playable puzzle');
    }
    return _puzzle!;
  }

  Future<void> _complete(
    PracticePuzzleOutcome outcome, {
    int extraCorrect = 0,
  }) async {
    final p = _playable();
    await repository.saveAttempt(
      OfflinePracticeAttempt(
        attemptId: _attemptId,
        ownerKey: ownerKey,
        sessionId: sessionId,
        puzzleId: p.puzzleId,
        rating: p.rating,
        themes: p.themes,
        outcome: outcome,
        wrongMoves: _wrong,
        correctMoves: _correct + extraCorrect,
        hintCount: _hinted.length,
        durationMilliseconds: _clock.elapsedMilliseconds,
        startedAtUtc: _started,
        completedAtUtc: DateTime.now().toUtc(),
      ),
    );
    _outcome = outcome;
    _clock.stop();
  }

  Future<({bool isCorrect, bool puzzleSolved, String? opponentMove})>
  submitMove(String move) => _exclusive(() async {
    final p = _playable();
    final normalized = move.trim().toLowerCase();
    if (!RegExp(r'^[a-h][1-8][a-h][1-8][qrbn]?$').hasMatch(normalized)) {
      throw ArgumentError('Invalid UCI');
    }
    if (normalized != p.moves[_index]) {
      _wrong++;
      return (isCorrect: false, puzzleSolved: false, opponentMove: null);
    }
    if (_index + 1 == p.moves.length) {
      await _complete(PracticePuzzleOutcome.solved, extraCorrect: 1);
      _index++;
      _correct++;
      return (isCorrect: true, puzzleSolved: true, opponentMove: null);
    }
    final opponent = p.moves[_index + 1];
    _index += 2;
    _correct++;
    return (isCorrect: true, puzzleSolved: false, opponentMove: opponent);
  });
  Future<String> useHint() => _exclusive(() async {
    final p = _playable();
    _hinted.add(_index);
    return p.moves[_index];
  });
  Future<void> skip() =>
      _exclusive(() => _complete(PracticePuzzleOutcome.skipped));
  Future<List<String>> revealSolution() => _exclusive(() async {
    final moves = List<String>.unmodifiable(_playable().moves.skip(_index));
    await _complete(PracticePuzzleOutcome.solutionRevealed);
    return moves;
  });
  Future<void> finish() => _exclusive(() async {
    _finished = true;
    _clock.stop();
  });
}
