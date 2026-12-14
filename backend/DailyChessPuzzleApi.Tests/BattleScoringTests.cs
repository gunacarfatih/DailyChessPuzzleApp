using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BattleScoringTests
{
    private readonly BattleScoringService scoring =
        new(Options.Create(new BattleSettings()));

    [Theory]
    [InlineData(800, 100)]
    [InlineData(1000, 125)]
    [InlineData(1200, 150)]
    [InlineData(1600, 200)]
    [InlineData(2000, 250)]
    [InlineData(2400, 300)]
    [InlineData(2800, 350)]
    [InlineData(3200, 400)]
    public void Base_score_is_rating_divided_by_eight(
        int rating, int expected)
    {
        Assert.Equal((decimal)expected,
            scoring.GetBaseScore(rating));
    }

    [Theory]
    [InlineData(800, 0, "100")]
    [InlineData(800, 1, "75")]
    [InlineData(800, 2, "56.25")]
    [InlineData(800, 3, "42.1875")]
    [InlineData(800, 4, "31.6406")]
    [InlineData(1600, 1, "150")]
    [InlineData(3200, 0, "400")]
    [InlineData(3200, 1, "300")]
    [InlineData(3200, 2, "225")]
    [InlineData(3200, 3, "168.75")]
    public void Wrong_moves_reduce_remaining_score(
        int rating, int wrongMoves, string expected)
    {
        Assert.Equal(
            decimal.Parse(expected,
                System.Globalization.CultureInfo.InvariantCulture),
            scoring.GetSolvedPuzzleScore(rating, wrongMoves));
    }

    [Theory]
    [InlineData(800, 50)]
    [InlineData(1200, 75)]
    [InlineData(1600, 100)]
    [InlineData(2400, 150)]
    [InlineData(3200, 200)]
    public void Skip_penalty_is_half_of_base_score(
        int rating, int expected)
    {
        Assert.Equal((decimal)expected,
            scoring.GetSkipPenalty(rating));
    }

    [Theory]
    [InlineData(0, 800, -50)]
    [InlineData(25, 800, -25)]
    [InlineData(100, 800, 50)]
    [InlineData(-50, 1600, -150)]
    public void Skip_can_produce_negative_match_score(
        int score, int rating, int expected)
    {
        Assert.Equal((decimal)expected,
            scoring.ApplySkip(score, rating));
    }

    [Theory]
    [InlineData(0, 800, 0, 100)]
    [InlineData(100, 800, 1, 175)]
    [InlineData(-50, 800, 0, 50)]
    [InlineData(100, 3200, 2, 325)]
    public void Solved_puzzle_adds_remaining_score(
        int score, int rating, int wrongMoves, int expected)
    {
        Assert.Equal((decimal)expected,
            scoring.ApplySolvedPuzzle(
                score, rating, wrongMoves));
    }

    [Theory]
    [InlineData(0)]
    [InlineData(799)]
    [InlineData(3201)]
    [InlineData(-1)]
    public void Invalid_rating_is_rejected(int rating)
    {
        Assert.Throws<ArgumentOutOfRangeException>(
            () => scoring.GetBaseScore(rating));
    }

    [Fact]
    public void Negative_wrong_move_count_is_rejected()
    {
        Assert.Throws<ArgumentOutOfRangeException>(
            () => scoring.GetSolvedPuzzleScore(800, -1));
    }

    [Fact]
    public void Large_wrong_move_count_never_produces_negative_score()
    {
        Assert.Equal(0m,
            scoring.GetSolvedPuzzleScore(3200, 10000));
    }
}