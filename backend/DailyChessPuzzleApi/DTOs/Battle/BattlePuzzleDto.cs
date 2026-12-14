namespace DailyChessPuzzleApi.DTOs.Battle;

public sealed record BattlePuzzleDto(
    int PuzzleId,
    int Position,
    string Fen,
    int Rating,
    string[] PlayedMoves,
    int CurrentMoveIndex,
    int WrongMoves,
    decimal RemainingScore);