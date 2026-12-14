namespace DailyChessPuzzleApi.DTOs.Battle;

public sealed record BattleRatingQuotaDto(
    int DailyLimit,
    int CompletedMatches,
    int ReservedMatches,
    int RemainingMatches,
    DateOnly RatingDay,
    DateTime ResetsAtUtc);