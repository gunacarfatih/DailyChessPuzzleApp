using DailyChessPuzzleApi.Exceptions;

namespace DailyChessPuzzleApi.Services.Rush;

public static class RushLeaderboardPeriods
{
    public static string Normalize(string? period)
    {
        var normalized = period?.Trim().ToLowerInvariant()
            ?? "alltime";

        if (normalized is not
            ("daily" or "weekly" or "monthly" or "alltime"))
        {
            throw new AppException(
                400, "INVALID_LEADERBOARD_PERIOD");
        }

        return normalized;
    }

    public static DateOnly? GetStartDate(
        string period,
        DateOnly today)
    {
        return period switch
        {
            "daily" => today,

            "weekly" => today.AddDays(
                -((7 + (int)today.DayOfWeek -
                    (int)DayOfWeek.Monday) % 7)),

            "monthly" => new DateOnly(
                today.Year, today.Month, 1),

            "alltime" => null,

            _ => throw new AppException(
                400, "INVALID_LEADERBOARD_PERIOD")
        };
    }
}