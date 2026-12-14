namespace DailyChessPuzzleApi.DTOs.Rush;

public sealed record RushPuzzleDto(
    int PuzzleId,
    string Fen,
    int Rating,
    string[] PlayedMoves,
    int CurrentMoveIndex);