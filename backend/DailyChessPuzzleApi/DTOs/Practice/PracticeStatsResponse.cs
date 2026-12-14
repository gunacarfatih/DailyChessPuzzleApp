namespace DailyChessPuzzleApi.DTOs.Practice;

public sealed record PracticeStatsResponse(
    int TotalAttempts,
    int SolvedCount,
    int PerfectCount,
    int SkippedCount,
    int RevealedCount,
    long CorrectMoves,
    long WrongMoves,
    long HintCount,
    double Accuracy,
    double SolveRate,
    double AverageSolveSeconds,
    double TotalPracticeSeconds);