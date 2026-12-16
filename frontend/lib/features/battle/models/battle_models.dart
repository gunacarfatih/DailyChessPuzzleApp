import 'battle_enums.dart';

class BattlePlayer {
  const BattlePlayer({
    required this.publicId,
    required this.rating,
    required this.score,
    required this.solvedCount,
    required this.skippedCount,
    required this.wrongMoves,
    required this.puzzlePosition,
    required this.isConnected,
    required this.isForfeited,
    required this.isPuzzleSequenceExhausted,
    required this.actionVersion,
  });

  final String publicId;
  final int rating;
  final double score;
  final int solvedCount;
  final int skippedCount;
  final int wrongMoves;
  final int puzzlePosition;
  final bool isConnected;
  final bool isForfeited;
  final bool isPuzzleSequenceExhausted;
  final int actionVersion;

  factory BattlePlayer.fromJson(Map<String, dynamic> json) {
    return BattlePlayer(
      publicId: json['publicId'] as String,
      rating: json['rating'] as int,
      score: (json['score'] as num).toDouble(),
      solvedCount: json['solvedCount'] as int,
      skippedCount: json['skippedCount'] as int,
      wrongMoves: json['wrongMoves'] as int,
      puzzlePosition: json['puzzlePosition'] as int,
      isConnected: json['isConnected'] as bool,
      isForfeited: json['isForfeited'] as bool,
      isPuzzleSequenceExhausted: json['isPuzzleSequenceExhausted'] as bool,
      actionVersion: json['actionVersion'] as int? ?? 0,
    );
  }
}

class BattlePuzzle {
  const BattlePuzzle({
    required this.puzzleId,
    required this.position,
    required this.fen,
    required this.rating,
    required this.playedMoves,
    required this.currentMoveIndex,
    required this.wrongMoves,
    required this.remainingScore,
  });

  final int puzzleId;
  final int position;
  final String fen;
  final int rating;
  final List<String> playedMoves;
  final int currentMoveIndex;
  final int wrongMoves;
  final double remainingScore;

  factory BattlePuzzle.fromJson(Map<String, dynamic> json) {
    return BattlePuzzle(
      puzzleId: json['puzzleId'] as int,
      position: json['position'] as int,
      fen: json['fen'] as String,
      rating: json['rating'] as int,
      playedMoves: List<String>.unmodifiable(
        (json['playedMoves'] as List).cast<String>(),
      ),
      currentMoveIndex: json['currentMoveIndex'] as int,
      wrongMoves: json['wrongMoves'] as int,
      remainingScore: (json['remainingScore'] as num).toDouble(),
    );
  }
}

class BattleSession {
  const BattleSession({
    required this.matchId,
    required this.type,
    required this.status,
    required this.durationSeconds,
    required this.version,
    required this.serverTimeUtc,
    required this.createdAtUtc,
    required this.startedAtUtc,
    required this.deadlineUtc,
    required this.completedAtUtc,
    required this.reconnectDeadlineUtc,
    required this.player,
    required this.opponent,
    required this.puzzle,
    required this.outcome,
    required this.completionReason,
    required this.isCorrect,
    required this.puzzleSolved,
    required this.opponentMove,
    required this.scoreChange,
    this.isRatingFinalized = false,
    this.ratingBefore,
    this.ratingAfter,
    this.ratingChange,
  });

  final String matchId;
  final BattleMatchType type;
  final BattleMatchStatus status;
  final int durationSeconds;
  final int version;
  final DateTime serverTimeUtc;
  final DateTime createdAtUtc;
  final DateTime? startedAtUtc;
  final DateTime? deadlineUtc;
  final DateTime? completedAtUtc;
  final DateTime? reconnectDeadlineUtc;
  final BattlePlayer player;
  final BattlePlayer opponent;
  final BattlePuzzle? puzzle;
  final BattleOutcome? outcome;
  final BattleCompletionReason? completionReason;
  final bool? isCorrect;
  final bool puzzleSolved;
  final String? opponentMove;
  final double scoreChange;
  final bool isRatingFinalized;
  final int? ratingBefore;
  final int? ratingAfter;
  final int? ratingChange;

  bool get hasFinalRating =>
      isRatingFinalized &&
      ratingBefore != null &&
      ratingAfter != null &&
      ratingChange != null;

  factory BattleSession.fromJson(Map<String, dynamic> json) {
    return BattleSession(
      matchId: json['matchId'] as String,
      type: BattleMatchType.fromJson(json['type']),
      status: BattleMatchStatus.fromJson(json['status']),
      durationSeconds: json['durationSeconds'] as int,
      version: json['version'] as int,
      serverTimeUtc: DateTime.parse(json['serverTimeUtc'] as String).toUtc(),
      createdAtUtc: DateTime.parse(json['createdAtUtc'] as String).toUtc(),
      startedAtUtc: json['startedAtUtc'] == null
          ? null
          : DateTime.parse(json['startedAtUtc'] as String).toUtc(),
      deadlineUtc: json['deadlineUtc'] == null
          ? null
          : DateTime.parse(json['deadlineUtc'] as String).toUtc(),
      completedAtUtc: json['completedAtUtc'] == null
          ? null
          : DateTime.parse(json['completedAtUtc'] as String).toUtc(),
      reconnectDeadlineUtc: json['reconnectDeadlineUtc'] == null
          ? null
          : DateTime.parse(json['reconnectDeadlineUtc'] as String).toUtc(),
      player: BattlePlayer.fromJson(
        Map<String, dynamic>.from(json['player'] as Map),
      ),
      opponent: BattlePlayer.fromJson(
        Map<String, dynamic>.from(json['opponent'] as Map),
      ),
      puzzle: json['puzzle'] == null
          ? null
          : BattlePuzzle.fromJson(
              Map<String, dynamic>.from(json['puzzle'] as Map),
            ),
      outcome: json['outcome'] == null
          ? null
          : BattleOutcome.fromJson(json['outcome']),
      completionReason: json['completionReason'] == null
          ? null
          : BattleCompletionReason.fromJson(json['completionReason']),
      isCorrect: json['isCorrect'] == null ? null : json['isCorrect'] as bool,
      puzzleSolved: json['puzzleSolved'] as bool? ?? false,
      opponentMove: json['opponentMove'] == null
          ? null
          : json['opponentMove'] as String,
      scoreChange: (json['scoreChange'] as num?)?.toDouble() ?? 0.0,
      isRatingFinalized: json['isRatingFinalized'] as bool? ?? false,
      ratingBefore: json['ratingBefore'] as int?,
      ratingAfter: json['ratingAfter'] as int?,
      ratingChange: json['ratingChange'] as int?,
    );
  }
}

class BattleQueueTicket {
  const BattleQueueTicket({
    required this.ticketId,
    required this.rating,
    required this.durationSeconds,
    required this.enqueuedAtUtc,
  });

  final String ticketId;
  final int rating;
  final int durationSeconds;
  final DateTime enqueuedAtUtc;

  factory BattleQueueTicket.fromJson(Map<String, dynamic> json) {
    return BattleQueueTicket(
      ticketId: json['ticketId'] as String,
      rating: json['rating'] as int,
      durationSeconds: json['durationSeconds'] as int,
      enqueuedAtUtc: DateTime.parse(json['enqueuedAtUtc'] as String).toUtc(),
    );
  }
}

class BattleQueueResponse {
  const BattleQueueResponse({required this.status, required this.entry});

  final BattleQueueStatus status;
  final BattleQueueTicket? entry;

  factory BattleQueueResponse.fromJson(Map<String, dynamic> json) {
    return BattleQueueResponse(
      status: BattleQueueStatus.fromJson(json['status']),
      entry: json['entry'] == null
          ? null
          : BattleQueueTicket.fromJson(
              Map<String, dynamic>.from(json['entry'] as Map),
            ),
    );
  }
}

class BattleInvitation {
  const BattleInvitation({
    required this.invitationId,
    required this.senderPublicId,
    required this.recipientPublicId,
    required this.matchType,
    required this.status,
    required this.durationSeconds,
    required this.createdAtUtc,
    required this.expiresAtUtc,
    required this.respondedAtUtc,
    required this.matchId,
    required this.conversationId,
    required this.rematchOfId,
    required this.version,
  });

  final String invitationId;
  final String? senderPublicId;
  final String? recipientPublicId;
  final BattleMatchType matchType;
  final BattleInvitationStatus status;
  final int durationSeconds;
  final DateTime createdAtUtc;
  final DateTime expiresAtUtc;
  final DateTime? respondedAtUtc;
  final String? matchId;
  final String? conversationId;
  final String? rematchOfId;
  final int version;

  factory BattleInvitation.fromJson(Map<String, dynamic> json) {
    return BattleInvitation(
      invitationId: json['invitationId'] as String,
      senderPublicId: json['senderPublicId'] == null
          ? null
          : json['senderPublicId'] as String,
      recipientPublicId: json['recipientPublicId'] == null
          ? null
          : json['recipientPublicId'] as String,
      matchType: BattleMatchType.fromJson(json['matchType']),
      status: BattleInvitationStatus.fromJson(json['status']),
      durationSeconds: json['durationSeconds'] as int,
      createdAtUtc: DateTime.parse(json['createdAtUtc'] as String).toUtc(),
      expiresAtUtc: DateTime.parse(json['expiresAtUtc'] as String).toUtc(),
      respondedAtUtc: json['respondedAtUtc'] == null
          ? null
          : DateTime.parse(json['respondedAtUtc'] as String).toUtc(),
      matchId: json['matchId'] == null ? null : json['matchId'] as String,
      conversationId: json['conversationId'] == null
          ? null
          : json['conversationId'] as String,
      rematchOfId: json['rematchOfId'] == null
          ? null
          : json['rematchOfId'] as String,
      version: json['version'] as int,
    );
  }
}

class BattleProfile {
  const BattleProfile({
    required this.rating,
    required this.peakRating,
    required this.rankedWins,
    required this.rankedLosses,
    required this.rankedDraws,
    required this.rankedMatches,
    required this.rankedWinRate,
    required this.rankedFriendlyWins,
    required this.rankedFriendlyLosses,
    required this.rankedFriendlyDraws,
    required this.rankedFriendlyMatches,
    required this.rankedFriendlyWinRate,
    required this.friendlyWins,
    required this.friendlyLosses,
    required this.friendlyDraws,
    required this.friendlyMatches,
    required this.friendlyWinRate,
    required this.currentWinStreak,
    required this.bestWinStreak,
    required this.totalSolvedPuzzles,
    required this.totalSkippedPuzzles,
    required this.totalWrongMoves,
    required this.totalCorrectMoves,
    required this.accuracy,
  });

  final int rating;
  final int peakRating;
  final int rankedWins;
  final int rankedLosses;
  final int rankedDraws;
  final int rankedMatches;
  final double rankedWinRate;
  final int rankedFriendlyWins;
  final int rankedFriendlyLosses;
  final int rankedFriendlyDraws;
  final int rankedFriendlyMatches;
  final double rankedFriendlyWinRate;
  final int friendlyWins;
  final int friendlyLosses;
  final int friendlyDraws;
  final int friendlyMatches;
  final double friendlyWinRate;
  final int currentWinStreak;
  final int bestWinStreak;
  final int totalSolvedPuzzles;
  final int totalSkippedPuzzles;
  final int totalWrongMoves;
  final int totalCorrectMoves;
  final double accuracy;

  factory BattleProfile.fromJson(Map<String, dynamic> json) {
    return BattleProfile(
      rating: json['rating'] as int,
      peakRating: json['peakRating'] as int,
      rankedWins: json['rankedWins'] as int,
      rankedLosses: json['rankedLosses'] as int,
      rankedDraws: json['rankedDraws'] as int,
      rankedMatches: json['rankedMatches'] as int,
      rankedWinRate: (json['rankedWinRate'] as num).toDouble(),
      rankedFriendlyWins: json['rankedFriendlyWins'] as int,
      rankedFriendlyLosses: json['rankedFriendlyLosses'] as int,
      rankedFriendlyDraws: json['rankedFriendlyDraws'] as int,
      rankedFriendlyMatches: json['rankedFriendlyMatches'] as int,
      rankedFriendlyWinRate: (json['rankedFriendlyWinRate'] as num).toDouble(),
      friendlyWins: json['friendlyWins'] as int,
      friendlyLosses: json['friendlyLosses'] as int,
      friendlyDraws: json['friendlyDraws'] as int,
      friendlyMatches: json['friendlyMatches'] as int,
      friendlyWinRate: (json['friendlyWinRate'] as num).toDouble(),
      currentWinStreak: json['currentWinStreak'] as int,
      bestWinStreak: json['bestWinStreak'] as int,
      totalSolvedPuzzles: json['totalSolvedPuzzles'] as int,
      totalSkippedPuzzles: json['totalSkippedPuzzles'] as int,
      totalWrongMoves: json['totalWrongMoves'] as int,
      totalCorrectMoves: json['totalCorrectMoves'] as int,
      accuracy: (json['accuracy'] as num).toDouble(),
    );
  }
}

class BattleHistoryItem {
  const BattleHistoryItem({
    required this.matchId,
    required this.type,
    required this.outcome,
    required this.completionReason,
    required this.durationSeconds,
    required this.opponentPublicId,
    required this.opponentUsername,
    required this.score,
    required this.opponentScore,
    required this.solvedCount,
    required this.skippedCount,
    required this.wrongMoves,
    required this.ratingBefore,
    required this.ratingAfter,
    required this.ratingChange,
    required this.isForfeit,
    required this.completedAtUtc,
  });

  final String matchId;
  final BattleMatchType type;
  final BattleOutcome outcome;
  final BattleCompletionReason completionReason;
  final int durationSeconds;
  final String? opponentPublicId;
  final String? opponentUsername;
  final double score;
  final double opponentScore;
  final int solvedCount;
  final int skippedCount;
  final int wrongMoves;
  final int ratingBefore;
  final int ratingAfter;
  final int ratingChange;
  final bool isForfeit;
  final DateTime completedAtUtc;

  factory BattleHistoryItem.fromJson(Map<String, dynamic> json) {
    return BattleHistoryItem(
      matchId: json['matchId'] as String,
      type: BattleMatchType.fromJson(json['type']),
      outcome: BattleOutcome.fromJson(json['outcome']),
      completionReason: BattleCompletionReason.fromJson(
        json['completionReason'],
      ),
      durationSeconds: json['durationSeconds'] as int,
      opponentPublicId: json['opponentPublicId'] == null
          ? null
          : json['opponentPublicId'] as String,
      opponentUsername: json['opponentUsername'] == null
          ? null
          : json['opponentUsername'] as String,
      score: (json['score'] as num).toDouble(),
      opponentScore: (json['opponentScore'] as num).toDouble(),
      solvedCount: json['solvedCount'] as int,
      skippedCount: json['skippedCount'] as int,
      wrongMoves: json['wrongMoves'] as int,
      ratingBefore: json['ratingBefore'] as int,
      ratingAfter: json['ratingAfter'] as int,
      ratingChange: json['ratingChange'] as int,
      isForfeit: json['isForfeit'] as bool,
      completedAtUtc: DateTime.parse(json['completedAtUtc'] as String).toUtc(),
    );
  }
}

class BattleRatingQuota {
  const BattleRatingQuota({
    required this.dailyLimit,
    required this.completedMatches,
    required this.reservedMatches,
    required this.remainingMatches,
    required this.ratingDay,
    required this.resetsAtUtc,
  });

  final int dailyLimit;
  final int completedMatches;
  final int reservedMatches;
  final int remainingMatches;
  final String ratingDay;
  final DateTime resetsAtUtc;

  factory BattleRatingQuota.fromJson(Map<String, dynamic> json) {
    return BattleRatingQuota(
      dailyLimit: json['dailyLimit'] as int,
      completedMatches: json['completedMatches'] as int,
      reservedMatches: json['reservedMatches'] as int,
      remainingMatches: json['remainingMatches'] as int,
      ratingDay: json['ratingDay'] as String,
      resetsAtUtc: DateTime.parse(json['resetsAtUtc'] as String).toUtc(),
    );
  }
}

class BattleChanged {
  const BattleChanged({
    required this.matchId,
    required this.version,
    required this.status,
  });

  final String matchId;
  final int version;
  final BattleMatchStatus status;

  factory BattleChanged.fromJson(Map<String, dynamic> json) {
    return BattleChanged(
      matchId: json['matchId'] as String,
      version: json['version'] as int,
      status: BattleMatchStatus.fromJson(json['status']),
    );
  }
}

class BattleInvitationMessagePayload {
  const BattleInvitationMessagePayload({
    required this.invitationId,
    required this.senderPublicId,
    required this.recipientPublicId,
    required this.matchType,
    required this.durationSeconds,
    required this.expiresAtUtc,
  });

  final String invitationId;
  final String senderPublicId;
  final String recipientPublicId;
  final BattleMatchType matchType;
  final int durationSeconds;
  final DateTime expiresAtUtc;

  factory BattleInvitationMessagePayload.fromJson(Map<String, dynamic> json) {
    return BattleInvitationMessagePayload(
      invitationId: json['invitationId'] as String,
      senderPublicId: json['senderPublicId'] as String,
      recipientPublicId: json['recipientPublicId'] as String,
      matchType: BattleMatchType.fromJson(json['matchType']),
      durationSeconds: json['durationSeconds'] as int,
      expiresAtUtc: DateTime.parse(json['expiresAtUtc'] as String).toUtc(),
    );
  }
}

class BattleResultMessagePayload {
  const BattleResultMessagePayload({
    required this.matchId,
    required this.playerAPublicId,
    required this.playerBPublicId,
    required this.matchType,
    required this.durationSeconds,
    required this.winnerPublicId,
    required this.playerAScore,
    required this.playerBScore,
    required this.playerARatingChange,
    required this.playerBRatingChange,
    required this.completionReason,
    required this.completedAtUtc,
  });

  final String matchId;
  final String playerAPublicId;
  final String playerBPublicId;
  final BattleMatchType matchType;
  final int durationSeconds;
  final String? winnerPublicId;
  final double playerAScore;
  final double playerBScore;
  final int playerARatingChange;
  final int playerBRatingChange;
  final BattleCompletionReason completionReason;
  final DateTime completedAtUtc;

  factory BattleResultMessagePayload.fromJson(Map<String, dynamic> json) {
    return BattleResultMessagePayload(
      matchId: json['matchId'] as String,
      playerAPublicId: json['playerAPublicId'] as String,
      playerBPublicId: json['playerBPublicId'] as String,
      matchType: BattleMatchType.fromJson(json['matchType']),
      durationSeconds: json['durationSeconds'] as int,
      winnerPublicId: json['winnerPublicId'] == null
          ? null
          : json['winnerPublicId'] as String,
      playerAScore: (json['playerAScore'] as num).toDouble(),
      playerBScore: (json['playerBScore'] as num).toDouble(),
      playerARatingChange: json['playerARatingChange'] as int,
      playerBRatingChange: json['playerBRatingChange'] as int,
      completionReason: BattleCompletionReason.fromJson(
        json['completionReason'],
      ),
      completedAtUtc: DateTime.parse(json['completedAtUtc'] as String).toUtc(),
    );
  }
}

extension BattleSessionState on BattleSession {
  bool get isWaiting => status == BattleMatchStatus.waiting;

  bool get isActive => status == BattleMatchStatus.active;

  bool get isCompleted =>
      status == BattleMatchStatus.completed ||
      status == BattleMatchStatus.cancelled;

  bool get canPlay =>
      isActive &&
      puzzle != null &&
      player.isConnected &&
      !player.isForfeited &&
      !player.isPuzzleSequenceExhausted;
}

extension BattleQueueState on BattleQueueResponse {
  bool get isQueued =>
      status == BattleQueueStatus.queued ||
      status == BattleQueueStatus.alreadyQueued;

  bool get hasMatch =>
      status == BattleQueueStatus.matched ||
      status == BattleQueueStatus.alreadyInMatch;
}

extension BattleInvitationState on BattleInvitation {
  bool get isPending => status == BattleInvitationStatus.pending;
}
