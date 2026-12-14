namespace DailyChessPuzzleApi.Models.Battle;

public sealed record BattlePuzzleEntry(
    int Position,
    int PuzzleId,
    int Rating);