import 'dart:convert';

class OfflinePracticePuzzle {
  OfflinePracticePuzzle({
    required this.puzzleId,
    required this.fen,
    required this.rating,
    required List<String> moves,
    required List<String> themes,
    required this.downloadedAtUtc,
  }) : moves = List.unmodifiable(moves),
       themes = List.unmodifiable(themes.toSet()) {
    if (puzzleId <= 0 ||
        fen.trim().isEmpty ||
        rating < 800 ||
        rating > 3200 ||
        moves.length < 2 ||
        moves.length.isOdd ||
        moves.any(
          (m) => !RegExp(r'^[a-h][1-8][a-h][1-8][qrbn]?$').hasMatch(m),
        )) {
      throw const FormatException('Invalid offline puzzle');
    }
  }
  final int puzzleId, rating;
  final String fen;
  final List<String> moves, themes;
  final DateTime downloadedAtUtc;
  Map<String, Object?> toRow() => {
    'puzzle_id': puzzleId,
    'fen': fen,
    'rating': rating,
    'moves': jsonEncode(moves),
    'themes': jsonEncode(themes),
    'downloaded_at': downloadedAtUtc.millisecondsSinceEpoch,
  };
  factory OfflinePracticePuzzle.fromRow(Map<String, Object?> row) =>
      OfflinePracticePuzzle(
        puzzleId: row['puzzle_id'] as int,
        fen: row['fen'] as String,
        rating: row['rating'] as int,
        moves: List<String>.from(jsonDecode(row['moves'] as String) as List),
        themes: List<String>.from(jsonDecode(row['themes'] as String) as List),
        downloadedAtUtc: DateTime.fromMillisecondsSinceEpoch(
          row['downloaded_at'] as int,
          isUtc: true,
        ),
      );
}
