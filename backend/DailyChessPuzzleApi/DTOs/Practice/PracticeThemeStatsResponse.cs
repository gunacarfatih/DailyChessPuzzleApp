namespace DailyChessPuzzleApi.DTOs.Practice;

public sealed record PracticeThemeStatsResponse(
    string Theme,
    int Attempts,
    int Solved,
    int Perfect,
    double SolveRate,
    double Accuracy);