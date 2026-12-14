using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BattleEloTests
{
    private readonly BattleEloService elo =
        new(Options.Create(new BattleSettings()));

    [Theory]
    [InlineData(BattleMatchType.Ranked, 32)]
    [InlineData(BattleMatchType.RankedFriendly, 16)]
    [InlineData(BattleMatchType.Friendly, 0)]
    public void Correct_k_factor_is_selected(
        BattleMatchType type, int expected)
    {
        Assert.Equal(expected, elo.GetKFactor(type));
    }

    [Theory]
    [InlineData(BattleMatchType.Ranked, BattleOutcome.Win, 16)]
    [InlineData(BattleMatchType.Ranked, BattleOutcome.Loss, -16)]
    [InlineData(BattleMatchType.Ranked, BattleOutcome.Draw, 0)]
    [InlineData(BattleMatchType.Ranked, BattleOutcome.Cancelled, 0)]
    [InlineData(BattleMatchType.RankedFriendly, BattleOutcome.Win, 8)]
    [InlineData(BattleMatchType.RankedFriendly, BattleOutcome.Loss, -8)]
    [InlineData(BattleMatchType.RankedFriendly, BattleOutcome.Draw, 0)]
    [InlineData(BattleMatchType.RankedFriendly, BattleOutcome.Cancelled, 0)]
    [InlineData(BattleMatchType.Friendly, BattleOutcome.Win, 0)]
    [InlineData(BattleMatchType.Friendly, BattleOutcome.Loss, 0)]
    [InlineData(BattleMatchType.Friendly, BattleOutcome.Draw, 0)]
    [InlineData(BattleMatchType.Friendly, BattleOutcome.Cancelled, 0)]
    public void Equal_rating_change_is_correct(
        BattleMatchType type,
        BattleOutcome outcome,
        int expected)
    {
        Assert.Equal(expected,
            elo.CalculateChange(1200, 1200, outcome, type));
    }

    [Theory]
    [InlineData(800, 1200, BattleOutcome.Win, 29)]
    [InlineData(1200, 800, BattleOutcome.Win, 3)]
    [InlineData(800, 1200, BattleOutcome.Loss, -3)]
    [InlineData(1200, 800, BattleOutcome.Loss, -29)]
    [InlineData(800, 1200, BattleOutcome.Draw, 13)]
    [InlineData(1200, 800, BattleOutcome.Draw, -13)]
    public void Unequal_rating_change_is_correct(
        int player, int opponent,
        BattleOutcome outcome, int expected)
    {
        Assert.Equal(expected,
            elo.CalculateChange(
                player, opponent, outcome,
                BattleMatchType.Ranked));
    }

    [Fact]
    public void Equal_players_have_equal_expected_score()
    {
        Assert.Equal(0.5d,
            elo.GetExpectedScore(1200, 1200), 10);
    }

    [Theory]
    [InlineData(800, 1200)]
    [InlineData(1200, 1600)]
    [InlineData(2000, 800)]
    [InlineData(0, 3200)]
    public void Expected_scores_are_complementary(
        int first, int second)
    {
        Assert.Equal(1d,
            elo.GetExpectedScore(first, second) +
            elo.GetExpectedScore(second, first), 10);
    }

    [Theory]
    [InlineData(-1, 1200)]
    [InlineData(1200, -1)]
    public void Negative_rating_is_rejected(
        int first, int second)
    {
        Assert.Throws<ArgumentOutOfRangeException>(
            () => elo.GetExpectedScore(first, second));
    }
}