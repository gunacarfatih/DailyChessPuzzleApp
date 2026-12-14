using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.DTOs.Battle;

public sealed record BattleResultMessagePayload(
    Guid MatchId,
    string PlayerAPublicId,
    string PlayerBPublicId,
    BattleMatchType MatchType,
    int DurationSeconds,
    string? WinnerPublicId,
    decimal PlayerAScore,
    decimal PlayerBScore,
    int PlayerARatingChange,
    int PlayerBRatingChange,
    BattleCompletionReason CompletionReason,
    DateTime CompletedAtUtc);