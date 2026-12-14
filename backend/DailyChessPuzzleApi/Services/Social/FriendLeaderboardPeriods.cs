using System.Globalization;
using DailyChessPuzzleApi.Exceptions;

namespace DailyChessPuzzleApi.Services.Social;

public static class FriendLeaderboardPeriods
{
    public static string Normalize(string? period)
    {
        var normalized = string.IsNullOrWhiteSpace(period)
            ? "daily"
            : period.Trim().ToLowerInvariant();

        if (normalized is not
            ("daily" or "weekly" or "monthly" or "alltime"))
        {
            throw new AppException(
                400, "INVALID_LEADERBOARD_PERIOD");
        }

        return normalized;
    }

    public static string GetPeriodKey(
        string period,
        DateOnly today)
    {
        return Normalize(period) switch
        {
            "daily" => today.ToString(
                "yyyy-MM-dd",
                CultureInfo.InvariantCulture),

            "weekly" => GetWeeklyKey(today),

            "monthly" => today.ToString(
                "yyyy-MM",
                CultureInfo.InvariantCulture),

            "alltime" => "all",

            _ => throw new InvalidOperationException()
        };
    }

    public static DateOnly? GetStartDate(
        string period,
        DateOnly today)
    {
        return Normalize(period) switch
        {
            "daily" => today,

            "weekly" => today.AddDays(
                -(((int)today.DayOfWeek + 6) % 7)),

            "monthly" => new DateOnly(
                today.Year, today.Month, 1),

            "alltime" => null,

            _ => throw new InvalidOperationException()
        };
    }

    private static string GetWeeklyKey(DateOnly today)
    {
        var date = today.ToDateTime(TimeOnly.MinValue);

        return FormattableString.Invariant(
            $"{ISOWeek.GetYear(date)}-W{ISOWeek.GetWeekOfYear(date):D2}");
    }
}