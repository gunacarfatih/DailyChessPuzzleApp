using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.DTOs.Battle;

public sealed record BattleHistoryItemDto(
    Guid MatchId,
    BattleMatchType Type,
    BattleOutcome Outcome,
    BattleCompletionReason CompletionReason,
    int DurationSeconds,
    string? OpponentPublicId,
    string? OpponentUsername,
    decimal Score,
    decimal OpponentScore,
    int SolvedCount,
    int SkippedCount,
    int WrongMoves,
    int RatingBefore,
    int RatingAfter,
    int RatingChange,
    bool IsForfeit,
    DateTime CompletedAtUtc);