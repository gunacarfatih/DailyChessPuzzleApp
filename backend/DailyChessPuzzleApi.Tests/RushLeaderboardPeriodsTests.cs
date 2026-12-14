using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Services.Rush;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class RushLeaderboardPeriodsTests
{
    [Theory]
    [InlineData(null, "alltime")]
    [InlineData("daily", "daily")]
    [InlineData(" DAILY ", "daily")]
    [InlineData("Weekly", "weekly")]
    [InlineData(" MONTHLY ", "monthly")]
    [InlineData("ALLTIME", "alltime")]
    public void Period_is_normalized(
        string? input, string expected)
    {
        Assert.Equal(
            expected,
            RushLeaderboardPeriods.Normalize(input));
    }

    [Theory]
    [InlineData("")]
    [InlineData(" ")]
    [InlineData("yearly")]
    [InlineData("custom")]
    [InlineData("invalid")]
    public void Invalid_period_is_rejected(string period)
    {
        Assert.Throws<AppException>(() =>
            RushLeaderboardPeriods.Normalize(period));
    }

    [Fact]
    public void Daily_period_starts_today()
    {
        var today = new DateOnly(2026, 12, 14);

        Assert.Equal(
            today,
            RushLeaderboardPeriods.GetStartDate(
                "daily", today));
    }

    [Theory]
    [InlineData(14)]
    [InlineData(15)]
    [InlineData(16)]
    [InlineData(17)]
    [InlineData(18)]
    [InlineData(19)]
    [InlineData(20)]
    public void Weekly_period_starts_on_monday(int day)
    {
        var today = new DateOnly(2026, 12, day);

        Assert.Equal(
            new DateOnly(2026, 12, 14),
            RushLeaderboardPeriods.GetStartDate(
                "weekly", today));
    }

    [Fact]
    public void Weekly_period_can_cross_month_boundary()
    {
        Assert.Equal(
            new DateOnly(2026, 11, 30),
            RushLeaderboardPeriods.GetStartDate(
                "weekly",
                new DateOnly(2026, 12, 1)));
    }

    [Fact]
    public void Weekly_period_can_cross_year_boundary()
    {
        Assert.Equal(
            new DateOnly(2026, 12, 28),
            RushLeaderboardPeriods.GetStartDate(
                "weekly",
                new DateOnly(2027, 1, 1)));
    }

    [Fact]
    public void Monthly_period_starts_on_first_day()
    {
        Assert.Equal(
            new DateOnly(2026, 12, 1),
            RushLeaderboardPeriods.GetStartDate(
                "monthly",
                new DateOnly(2026, 12, 14)));
    }

    [Fact]
    public void Alltime_has_no_start_date()
    {
        Assert.Null(
            RushLeaderboardPeriods.GetStartDate(
                "alltime",
                new DateOnly(2026, 12, 14)));
    }

    [Fact]
    public void Unknown_start_date_period_is_rejected()
    {
        Assert.Throws<AppException>(() =>
            RushLeaderboardPeriods.GetStartDate(
                "yearly",
                new DateOnly(2026, 12, 14)));
    }
}