using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BattleMatchmakingTests
{
    private readonly BattleMatchmakingRules rules =
        new(Options.Create(new BattleSettings()));

    [Theory]
    [InlineData(0, 100)]
    [InlineData(1, 100)]
    [InlineData(9, 100)]
    [InlineData(10, 200)]
    [InlineData(19, 200)]
    [InlineData(20, 300)]
    [InlineData(29, 300)]
    [InlineData(30, 400)]
    [InlineData(39, 400)]
    [InlineData(40, 500)]
    [InlineData(50, 500)]
    [InlineData(60, 500)]
    [InlineData(300, 500)]
    [InlineData(3600, 500)]
    public void Rating_range_expands_with_waiting_time(
        int seconds, int expected)
    {
        Assert.Equal(expected,
            rules.GetRatingRange(
                TimeSpan.FromSeconds(seconds)));
    }

    [Theory]
    [InlineData(1200, 1200, 0, 0, true)]
    [InlineData(1200, 1300, 0, 0, true)]
    [InlineData(1200, 1301, 0, 0, false)]
    [InlineData(1200, 1100, 0, 0, true)]
    [InlineData(1200, 1099, 0, 0, false)]
    [InlineData(1200, 1400, 10, 10, true)]
    [InlineData(1200, 1401, 10, 10, false)]
    [InlineData(1200, 1500, 20, 20, true)]
    [InlineData(1200, 1600, 30, 30, true)]
    [InlineData(1200, 1700, 40, 40, true)]
    [InlineData(1200, 1701, 300, 300, false)]
    [InlineData(1200, 1500, 40, 0, false)]
    [InlineData(1200, 1500, 0, 40, false)]
    [InlineData(1200, 1500, 40, 20, true)]
    [InlineData(1200, 1500, 20, 40, true)]
    public void Both_players_must_accept_rating_difference(
        int first, int second,
        int firstWait, int secondWait, bool expected)
    {
        Assert.Equal(expected, rules.CanMatch(
            first,
            TimeSpan.FromSeconds(firstWait),
            second,
            TimeSpan.FromSeconds(secondWait)));
    }

    [Fact]
    public void Negative_waiting_time_is_rejected()
    {
        Assert.Throws<ArgumentOutOfRangeException>(
            () => rules.GetRatingRange(
                TimeSpan.FromSeconds(-1)));
    }

    [Fact]
    public void Matching_is_symmetric()
    {
        Assert.Equal(
            rules.CanMatch(
                1200, TimeSpan.FromSeconds(20),
                1400, TimeSpan.FromSeconds(10)),
            rules.CanMatch(
                1400, TimeSpan.FromSeconds(10),
                1200, TimeSpan.FromSeconds(20)));
    }
}