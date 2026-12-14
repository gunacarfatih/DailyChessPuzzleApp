using DailyChessPuzzleApi.Models.Practice;

namespace DailyChessPuzzleApi.DTOs.Practice;

public sealed record PracticeSessionResponse(
    Guid SessionId,
    long Version,
    PracticeSessionStatus Status,
    PracticeDifficulty? Difficulty,
    string[] Themes,
    int SolvedCount,
    int PerfectCount,
    int SkippedCount,
    int RevealedCount,
    long TotalWrongMoves,
    long TotalCorrectMoves,
    long TotalHints,
    PracticePuzzleDto? Puzzle,
    bool? IsCorrect = null,
    string? OpponentMove = null,
    string? HintMove = null,
    string[]? Solution = null);