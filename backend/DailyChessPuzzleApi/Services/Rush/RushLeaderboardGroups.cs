namespace DailyChessPuzzleApi.Services.Rush;

public static class RushLeaderboardGroups
{
    public static string Create(
        int durationSeconds,
        string period,
        string? countryCode)
    {
        var country = string.IsNullOrWhiteSpace(countryCode)
            ? "global"
            : countryCode.Trim().ToUpperInvariant();

        return $"leaderboard:rush:{durationSeconds}:{period}:{country}";
    }
}