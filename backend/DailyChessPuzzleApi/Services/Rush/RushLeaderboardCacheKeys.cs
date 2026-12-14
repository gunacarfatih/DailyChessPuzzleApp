using System.Globalization;

namespace DailyChessPuzzleApi.Services.Rush;

public static class RushLeaderboardCacheKeys
{
    public static string Generation(
        int durationSeconds)
    {
        return $"rush:leaderboard:v1:{{{durationSeconds}}}:generation";
    }

    public static string Snapshot(
        int durationSeconds,
        string period,
        string? countryCode,
        DateOnly today,
        string generation,
        int limit)
    {
        var date = today.ToString(
            "yyyy-MM-dd",
            CultureInfo.InvariantCulture);

        return $"rush:leaderboard:v1:{{{durationSeconds}}}:" +
            $"{period}:{countryCode ?? "global"}:" +
            $"{date}:{generation}:{limit}";
    }
}