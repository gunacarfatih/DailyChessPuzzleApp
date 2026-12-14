namespace DailyChessPuzzleApi.DTOs.Rush;

public sealed record RushStatsResponse(
    int DurationSeconds,
    int TotalGames,
    int BestScore,
    int TotalSolved,
    int TotalWrongMoves,
    double AverageScore);