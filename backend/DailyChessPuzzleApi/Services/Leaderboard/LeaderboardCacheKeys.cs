namespace DailyChessPuzzleApi.Services;

public static class LeaderboardCacheKeys
{
    private const string Prefix =
        "DailyChessPuzzle_leaderboard:v3";

    public static string Build(
        string period,
        string periodKey,
        string? countryCode)
    {
        return $"{Prefix}:{period}:{periodKey}:{countryCode ?? "global"}";
    }

    public static string BuildCustomRange(
        DateOnly startDate,
        DateOnly endDate,
        string? countryCode,
        string versionFingerprint)
    {
        return $"{Prefix}:custom:{startDate:yyyy-MM-dd}:{endDate:yyyy-MM-dd}:{countryCode ?? "global"}:{versionFingerprint}";
    }
}
