namespace DailyChessPuzzleApi.DTOs.Practice;

public sealed record PracticeThemeInsightsResponse(
    int MinimumAttempts,
    int EligibleThemeCount,
    bool HasSufficientData,
    IReadOnlyList<PracticeThemeStatsResponse> StrongestThemes,
    IReadOnlyList<PracticeThemeStatsResponse> WeakestThemes);