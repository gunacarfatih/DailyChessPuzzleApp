using DailyChessPuzzleApi.Models.Rush;

namespace DailyChessPuzzleApi.DTOs.Rush;

public sealed record RushSessionResponse(
    Guid SessionId,
    int DurationSeconds,
    int Score,
    int WrongMoves,
    DateTime StartedAtUtc,
    DateTime DeadlineUtc,
    RushSessionStatus Status,
    long Version,
    RushPuzzleDto? Puzzle,
    bool? IsCorrect = null,
    bool PuzzleSolved = false,
    string? OpponentMove = null,
    int? MaximumWrongMoves = null);
