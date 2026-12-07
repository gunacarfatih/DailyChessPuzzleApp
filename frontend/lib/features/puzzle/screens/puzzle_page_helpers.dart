part of 'puzzle_page.dart';

mixin _PuzzleHelpers on _PuzzlePageBase {
  @override
  Position _buildPositionFromPlayedMoves(String fen, List<String> playedMoves) {
    Position position = Chess.fromSetup(Setup.parseFen(fen));

    for (final uci in playedMoves) {
      final move = NormalMove.fromUci(uci);

      if (!position.isLegal(move)) {
        throw FormatException('Sunucudan geçersiz hamle geldi: $uci');
      }

      position = position.play(move);
    }

    return position;
  }

  @override
  Position _positionAfterFirstMove(String fen, List<String> playedMoves) {
    final initialPosition = Chess.fromSetup(Setup.parseFen(fen));

    if (playedMoves.isEmpty) return initialPosition;

    final firstMove = NormalMove.fromUci(playedMoves.first);

    if (!initialPosition.isLegal(firstMove)) {
      throw FormatException('Başlangıç hamlesi geçersiz: ${playedMoves.first}');
    }

    return initialPosition.play(firstMove);
  }

  @override
  Move? _lastPlayedMove(List<String> playedMoves) {
    if (playedMoves.isEmpty) return null;

    return NormalMove.fromUci(playedMoves.last);
  }

  @override
  String _formatTime(int seconds) {
    return AppFormatters.duration(seconds, Localizations.localeOf(context));
  }

  // Liderlik tablosunu güvenli şekilde yeniler.
  // Generation değişmişse eski hesaptan gelen işlem yenileme yapamaz.
  @override
  Future<void> _refreshLeaderboardSafely({int? generation}) async {
    if (!mounted) return;

    if (generation != null && !_isCurrentGeneration(generation)) {
      return;
    }

    try {
      await context.read<LeaderboardProvider>().refreshLeaderboard();

      if (generation != null && !_isCurrentGeneration(generation)) {
        return;
      }
    } catch (error, stackTrace) {
      _debugLog('Liderlik tablosu yenileme hatası: $error');
      _debugLog('$stackTrace');
    }
  }

  @override
  Future<void> _refreshProfileSafely({required int generation}) async {
    if (!_isCurrentGeneration(generation) ||
        !_isAuthenticated ||
        !_puzzleSessionAuthenticated ||
        _puzzleUserId == null) {
      return;
    }

    try {
      final profileProvider = context.read<ProfileProvider>();

      if (!_isCurrentGeneration(generation)) return;

      await profileProvider.refreshAfterPuzzleCompletion();
    } catch (error, stackTrace) {
      if (!_isCurrentGeneration(generation)) return;

      _debugLog('Profil güncelleme hatası: $error');
      _debugLog('$stackTrace');
    }
  }
}
