using DailyChessPuzzleApi.Models.Practice;

namespace DailyChessPuzzleApi.DTOs.Practice;

public sealed record PracticePuzzleDto(
    int PuzzleId,
    string Fen,
    int Rating,
    string[] PlayedMoves,
    int CurrentMoveIndex,
    int WrongMoves,
    int HintCount,
    PracticePuzzleOutcome? Outcome);