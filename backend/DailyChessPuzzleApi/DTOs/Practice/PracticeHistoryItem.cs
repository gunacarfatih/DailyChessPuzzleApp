using DailyChessPuzzleApi.Models.Practice;

namespace DailyChessPuzzleApi.DTOs.Practice;

public sealed record PracticeHistoryItem(
    Guid AttemptId,
    Guid SessionId,
    int PuzzleId,
    int Rating,
    string Themes,
    PracticePuzzleOutcome Outcome,
    int WrongMoves,
    int CorrectMoves,
    int HintCount,
    long DurationMilliseconds,
    DateTime StartedAtUtc,
    DateTime CompletedAtUtc);