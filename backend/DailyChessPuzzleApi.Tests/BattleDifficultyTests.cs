using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BattleDifficultyTests
{
    private readonly BattleDifficultyService difficulty =
        new(Options.Create(new BattleSettings()));

    [Theory]
    [InlineData(0, 800, 1000)]
    [InlineData(4, 800, 1000)]
    [InlineData(5, 1000, 1200)]
    [InlineData(9, 1000, 1200)]
    [InlineData(10, 1200, 1400)]
    [InlineData(15, 1400, 1600)]
    [InlineData(20, 1600, 1800)]
    [InlineData(25, 1800, 2000)]
    [InlineData(30, 2000, 2200)]
    [InlineData(35, 2200, 2400)]
    [InlineData(40, 2400, 2600)]
    [InlineData(45, 2600, 2800)]
    [InlineData(50, 2800, 3000)]
    [InlineData(54, 2800, 3000)]
    [InlineData(55, 3000, 3200)]
    [InlineData(60, 3000, 3200)]
    [InlineData(100, 3000, 3200)]
    [InlineData(int.MaxValue, 3000, 3200)]
    public void Difficulty_increases_every_five_positions(
        int position, int minimum, int maximum)
    {
        var band = difficulty.GetRatingBand(position);

        Assert.Equal(minimum, band.MinimumRating);
        Assert.Equal(maximum, band.MaximumRating);
        Assert.Equal(maximum == 3200, band.IncludeMaximum);
    }

    [Fact]
    public void Negative_position_is_rejected()
    {
        Assert.Throws<ArgumentOutOfRangeException>(
            () => difficulty.GetRatingBand(-1));
    }
}