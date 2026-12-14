using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Battle;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BattleOutcomeTests
{
    private readonly BattleOutcomeResolver resolver = new();

    [Theory]
    [InlineData(100, 50, BattleOutcome.Win)]
    [InlineData(50, 100, BattleOutcome.Loss)]
    [InlineData(0, -50, BattleOutcome.Win)]
    [InlineData(-50, -100, BattleOutcome.Win)]
    [InlineData(-100, -50, BattleOutcome.Loss)]
    [InlineData(0, 0, BattleOutcome.Draw)]
    [InlineData(-50, -50, BattleOutcome.Draw)]
    public void Higher_score_wins(
        int first, int second, BattleOutcome expected)
    {
        Assert.Equal(expected, resolver.Resolve(
            new BattleScoreSnapshot(first, 0, 0, 0),
            new BattleScoreSnapshot(second, 0, 0, 0)));
    }

    [Fact]
    public void Score_has_priority_over_other_statistics()
    {
        Assert.Equal(BattleOutcome.Win, resolver.Resolve(
            new BattleScoreSnapshot(101, 1, 10, 20),
            new BattleScoreSnapshot(100, 10, 0, 0)));
    }

    [Theory]
    [InlineData(5, 4, BattleOutcome.Win)]
    [InlineData(4, 5, BattleOutcome.Loss)]
    [InlineData(5, 5, BattleOutcome.Draw)]
    public void More_solved_puzzles_break_score_tie(
        int first, int second, BattleOutcome expected)
    {
        Assert.Equal(expected, resolver.Resolve(
            new BattleScoreSnapshot(500, first, 0, 0),
            new BattleScoreSnapshot(500, second, 0, 0)));
    }

    [Fact]
    public void Solved_count_has_priority_over_penalties()
    {
        Assert.Equal(BattleOutcome.Win, resolver.Resolve(
            new BattleScoreSnapshot(500, 5, 10, 20),
            new BattleScoreSnapshot(500, 4, 0, 0)));
    }

    [Theory]
    [InlineData(1, 2, BattleOutcome.Win)]
    [InlineData(2, 1, BattleOutcome.Loss)]
    [InlineData(2, 2, BattleOutcome.Draw)]
    public void Fewer_skips_break_remaining_tie(
        int first, int second, BattleOutcome expected)
    {
        Assert.Equal(expected, resolver.Resolve(
            new BattleScoreSnapshot(500, 5, first, 0),
            new BattleScoreSnapshot(500, 5, second, 0)));
    }

    [Fact]
    public void Skip_count_has_priority_over_wrong_moves()
    {
        Assert.Equal(BattleOutcome.Win, resolver.Resolve(
            new BattleScoreSnapshot(500, 5, 1, 20),
            new BattleScoreSnapshot(500, 5, 2, 0)));
    }

    [Theory]
    [InlineData(0, 1, BattleOutcome.Win)]
    [InlineData(1, 0, BattleOutcome.Loss)]
    [InlineData(5, 5, BattleOutcome.Draw)]
    public void Fewer_wrong_moves_break_final_tie(
        int first, int second, BattleOutcome expected)
    {
        Assert.Equal(expected, resolver.Resolve(
            new BattleScoreSnapshot(500, 5, 2, first),
            new BattleScoreSnapshot(500, 5, 2, second)));
    }

    [Fact]
    public void Fractional_score_difference_is_preserved()
    {
        Assert.Equal(BattleOutcome.Win, resolver.Resolve(
            new BattleScoreSnapshot(100.0001m, 1, 0, 0),
            new BattleScoreSnapshot(100m, 1, 0, 0)));
    }
}