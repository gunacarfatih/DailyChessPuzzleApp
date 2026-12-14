namespace DailyChessPuzzleApi.Models.Battle;

public sealed record BattleMoveResult(
    bool IsCorrect,
    bool PuzzleSolved,
    string? OpponentMove,
    decimal AwardedScore);