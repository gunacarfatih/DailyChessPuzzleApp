using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.DTOs.Battle;

public sealed record BattleSessionResponse(
    Guid MatchId,
    BattleMatchType Type,
    BattleMatchStatus Status,
    int DurationSeconds,
    long Version,
    DateTime ServerTimeUtc,
    DateTime CreatedAtUtc,
    DateTime? StartedAtUtc,
    DateTime? DeadlineUtc,
    DateTime? CompletedAtUtc,
    DateTime? ReconnectDeadlineUtc,
    BattlePlayerDto Player,
    BattlePlayerDto Opponent,
    BattlePuzzleDto? Puzzle,
    BattleOutcome? Outcome,
    BattleCompletionReason? CompletionReason,
    bool? IsCorrect = null,
    bool PuzzleSolved = false,
    string? OpponentMove = null,
    decimal ScoreChange = 0m,
    bool IsRatingFinalized = false,
    int? RatingBefore = null,
    int? RatingAfter = null,
    int? RatingChange = null);