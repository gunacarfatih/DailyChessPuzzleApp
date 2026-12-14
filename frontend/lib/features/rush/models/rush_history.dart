import 'rush_session_status.dart';

class RushHistoryEntry {
  final String sessionId;
  final int durationSeconds;
  final int score;
  final int wrongMoves;
  final RushSessionStatus completionReason;
  final DateTime startedAtUtc;
  final DateTime completedAtUtc;

  const RushHistoryEntry({
    required this.sessionId,
    required this.durationSeconds,
    required this.score,
    required this.wrongMoves,
    required this.completionReason,
    required this.startedAtUtc,
    required this.completedAtUtc,
  });

  factory RushHistoryEntry.fromJson(
    Map<String, dynamic> json,
  ) {
    return RushHistoryEntry(
      sessionId: json['sessionId'] as String,
      durationSeconds: json['durationSeconds'] as int,
      score: json['score'] as int,
      wrongMoves: json['wrongMoves'] as int,
      completionReason: RushSessionStatus.fromJson(json['completionReason']),
      startedAtUtc: DateTime.parse(
        json['startedAtUtc'] as String,
      ).toUtc(),
      completedAtUtc: DateTime.parse(
        json['completedAtUtc'] as String,
      ).toUtc(),
    );
  }
}

class RushHistory {
  final int page;
  final int pageSize;
  final int totalCount;
  final List<RushHistoryEntry> entries;

  const RushHistory({
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.entries,
  });

  factory RushHistory.fromJson(Map<String, dynamic> json) {
    return RushHistory(
      page: json['page'] as int,
      pageSize: json['pageSize'] as int,
      totalCount: json['totalCount'] as int,
      entries: List.unmodifiable(
        (json['entries'] as List).map(
          (item) => RushHistoryEntry.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        ),
      ),
    );
  }
}