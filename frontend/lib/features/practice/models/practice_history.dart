import 'practice_enums.dart';

class PracticeHistoryItem {
  const PracticeHistoryItem({
    required this.attemptId,
    required this.sessionId,
    required this.puzzleId,
    required this.rating,
    required this.themes,
    required this.outcome,
    required this.wrongMoves,
    required this.correctMoves,
    required this.hintCount,
    required this.durationMilliseconds,
    required this.startedAtUtc,
    required this.completedAtUtc,
  });

  final String attemptId;
  final String sessionId;
  final int puzzleId;
  final int rating;
  final String themes;
  final PracticePuzzleOutcome outcome;
  final int wrongMoves;
  final int correctMoves;
  final int hintCount;
  final int durationMilliseconds;
  final DateTime startedAtUtc;
  final DateTime completedAtUtc;

  Duration get duration =>
      Duration(milliseconds: durationMilliseconds);

  factory PracticeHistoryItem.fromJson(
    Map<String, dynamic> json,
  ) {
    return PracticeHistoryItem(
      attemptId: json['attemptId'] as String,
      sessionId: json['sessionId'] as String,
      puzzleId: json['puzzleId'] as int,
      rating: json['rating'] as int,
      themes: json['themes'] as String,
      outcome: PracticePuzzleOutcome.fromJson(json['outcome']),
      wrongMoves: json['wrongMoves'] as int,
      correctMoves: json['correctMoves'] as int,
      hintCount: json['hintCount'] as int,
      durationMilliseconds:
          json['durationMilliseconds'] as int,
      startedAtUtc:
          DateTime.parse(json['startedAtUtc'] as String).toUtc(),
      completedAtUtc:
          DateTime.parse(json['completedAtUtc'] as String).toUtc(),
    );
  }
}

class PracticeHistory {
  const PracticeHistory({
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.hasNextPage,
    required this.items,
  });

  final int page;
  final int pageSize;
  final int totalCount;
  final bool hasNextPage;
  final List<PracticeHistoryItem> items;

  factory PracticeHistory.fromJson(
    Map<String, dynamic> json,
  ) {
    return PracticeHistory(
      page: json['page'] as int,
      pageSize: json['pageSize'] as int,
      totalCount: json['totalCount'] as int,
      hasNextPage: json['hasNextPage'] as bool,
      items: List<PracticeHistoryItem>.unmodifiable(
        (json['items'] as List).map(
          (item) => PracticeHistoryItem.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        ),
      ),
    );
  }
}