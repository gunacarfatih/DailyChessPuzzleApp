namespace DailyChessPuzzleApi.DTOs.Battle;

public sealed record BattlePlayerDto(
    string PublicId,
    int Rating,
    decimal Score,
    int SolvedCount,
    int SkippedCount,
    int WrongMoves,
    int PuzzlePosition,
    bool IsConnected,
    bool IsForfeited,
    bool IsPuzzleSequenceExhausted,
    long ActionVersion = 0);