using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Services.Social;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class FriendLeaderboardPeriodsTests
{
    [Theory]
    [InlineData(null, "daily")]
    [InlineData("", "daily")]
    [InlineData(" ", "daily")]
    [InlineData("daily", "daily")]
    [InlineData(" DAILY ", "daily")]
    [InlineData("weekly", "weekly")]
    [InlineData("WEEKLY", "weekly")]
    [InlineData("monthly", "monthly")]
    [InlineData("alltime", "alltime")]
    public void Period_is_normalized(
        string? input,
        string expected)
    {
        Assert.Equal(
            expected,
            FriendLeaderboardPeriods.Normalize(input));
    }

    [Theory]
    [InlineData("yearly")]
    [InlineData("bonus")]
    [InlineData("rush")]
    [InlineData("invalid")]
    public void Invalid_period_is_rejected(string input)
    {
        Assert.Throws<AppException>(
            () => FriendLeaderboardPeriods.Normalize(
                input));
    }

    [Theory]
    [InlineData("daily", 2026, 12, 14, "2026-12-14")]
    [InlineData("weekly", 2026, 12, 14, "2026-W51")]
    [InlineData("monthly", 2026, 12, 14, "2026-12")]
    [InlineData("alltime", 2026, 12, 14, "all")]
    [InlineData("weekly", 2021, 1, 1, "2020-W53")]
    [InlineData("weekly", 2024, 12, 30, "2025-W01")]
    public void Period_key_is_correct(
        string period,
        int year,
        int month,
        int day,
        string expected)
    {
        Assert.Equal(
            expected,
            FriendLeaderboardPeriods.GetPeriodKey(
                period,
                new DateOnly(year, month, day)));
    }

    [Theory]
    [InlineData("daily", 2026, 12, 16)]
    [InlineData("weekly", 2026, 12, 14)]
    [InlineData("monthly", 2026, 12, 1)]
    public void Period_start_date_is_correct(
        string period,
        int year,
        int month,
        int day)
    {
        var today = new DateOnly(2026, 12, 16);

        Assert.Equal(
            new DateOnly(year, month, day),
            FriendLeaderboardPeriods.GetStartDate(
                period, today));
    }
}