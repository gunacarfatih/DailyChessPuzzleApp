using DailyChessPuzzleApi.Services;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class LeaderboardCacheKeysTests
{
    [Theory]
    [InlineData("daily", "2026-12-07", null, "global")]
    [InlineData("daily", "2026-12-07", "TR", "TR")]
    [InlineData("weekly", "2026-W50", null, "global")]
    [InlineData("weekly", "2026-W50", "DE", "DE")]
    [InlineData("monthly", "2026-12", null, "global")]
    [InlineData("monthly", "2026-12", "FR", "FR")]
    [InlineData("alltime", "all", null, "global")]
    [InlineData("alltime", "all", "US", "US")]
    public void Build_preserves_existing_v3_format(
        string period,
        string periodKey,
        string? countryCode,
        string expectedCountry)
    {
        var expected =
            $"DailyChessPuzzle_leaderboard:v3:{period}:{periodKey}:{expectedCountry}";

        var actual = LeaderboardCacheKeys.Build(
            period,
            periodKey,
            countryCode);

        Assert.Equal(expected, actual);
    }

    [Theory]
    [InlineData("tr")]
    [InlineData("TR")]
    [InlineData("")]
    [InlineData(" TR ")]
    public void Build_preserves_country_code_without_normalization(
        string countryCode)
    {
        var actual = LeaderboardCacheKeys.Build(
            "daily",
            "2026-12-07",
            countryCode);

        Assert.Equal(
            $"DailyChessPuzzle_leaderboard:v3:daily:2026-12-07:{countryCode}",
            actual);
    }

    [Theory]
    [InlineData(null, "global")]
    [InlineData("TR", "TR")]
    [InlineData("DE", "DE")]
    public void BuildCustomRange_preserves_existing_v3_format(
        string? countryCode,
        string expectedCountry)
    {
        var actual = LeaderboardCacheKeys.BuildCustomRange(
            new DateOnly(2026, 12, 1),
            new DateOnly(2026, 12, 7),
            countryCode,
            "ABC123");

        Assert.Equal(
            $"DailyChessPuzzle_leaderboard:v3:custom:2026-12-01:2026-12-07:{expectedCountry}:ABC123",
            actual);
    }

    [Fact]
    public void BuildCustomRange_distinguishes_version_fingerprints()
    {
        var start = new DateOnly(2026, 12, 1);
        var end = new DateOnly(2026, 12, 7);

        var first = LeaderboardCacheKeys.BuildCustomRange(
            start, end, null, "VERSION1");

        var second = LeaderboardCacheKeys.BuildCustomRange(
            start, end, null, "VERSION2");

        Assert.NotEqual(first, second);
    }

    [Fact]
    public void Build_distinguishes_global_and_country_rankings()
    {
        var global = LeaderboardCacheKeys.Build(
            "daily", "2026-12-07", null);

        var country = LeaderboardCacheKeys.Build(
            "daily", "2026-12-07", "TR");

        Assert.NotEqual(global, country);
    }

    [Fact]
    public void Build_distinguishes_different_periods()
    {
        var keys = new[]
        {
            LeaderboardCacheKeys.Build(
                "daily", "2026-12-07", null),

            LeaderboardCacheKeys.Build(
                "weekly", "2026-W50", null),

            LeaderboardCacheKeys.Build(
                "monthly", "2026-12", null),

            LeaderboardCacheKeys.Build(
                "alltime", "all", null)
        };

        Assert.Equal(keys.Length, keys.Distinct().Count());
    }

    [Fact]
    public void BuildCustomRange_distinguishes_date_ranges()
    {
        var first = LeaderboardCacheKeys.BuildCustomRange(
            new DateOnly(2026, 12, 1),
            new DateOnly(2026, 12, 7),
            null,
            "ABC123");

        var second = LeaderboardCacheKeys.BuildCustomRange(
            new DateOnly(2026, 12, 2),
            new DateOnly(2026, 12, 7),
            null,
            "ABC123");

        Assert.NotEqual(first, second);
    }
}
