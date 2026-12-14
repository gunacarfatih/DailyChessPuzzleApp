namespace DailyChessPuzzleApi.Models.Battle;

public sealed record BattleScoreSnapshot(
    decimal Score,
    int SolvedCount,
    int SkippedCount,
    int WrongMoves);