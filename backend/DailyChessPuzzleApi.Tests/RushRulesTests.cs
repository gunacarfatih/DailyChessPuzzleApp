using DailyChessPuzzleApi.Models.Rush;
using DailyChessPuzzleApi.Services.Rush;
using DailyChessPuzzleApi.Settings;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class RushRulesTests
{
    private readonly RushRules _rules =
        new(new RushSettings());

    [Theory]
    [InlineData(180, true)]
    [InlineData(300, true)]
    [InlineData(0, false)]
    [InlineData(-1, false)]
    [InlineData(60, false)]
    [InlineData(179, false)]
    [InlineData(181, false)]
    [InlineData(299, false)]
    [InlineData(301, false)]
    [InlineData(600, false)]
    public void Duration_is_validated(
        int seconds, bool expected)
    {
        Assert.Equal(
            expected,
            _rules.IsAllowedDuration(seconds));
    }

    [Theory]
    [InlineData(0, 800, 1000, false)]
    [InlineData(4, 800, 1000, false)]
    [InlineData(5, 1000, 1200, false)]
    [InlineData(9, 1000, 1200, false)]
    [InlineData(10, 1200, 1400, false)]
    [InlineData(15, 1400, 1600, false)]
    [InlineData(20, 1600, 1800, false)]
    [InlineData(25, 1800, 2000, false)]
    [InlineData(30, 2000, 2200, false)]
    [InlineData(35, 2200, 2400, false)]
    [InlineData(40, 2400, 2600, false)]
    [InlineData(45, 2600, 2800, false)]
    [InlineData(50, 2800, 3000, false)]
    [InlineData(54, 2800, 3000, false)]
    [InlineData(55, 3000, 3200, true)]
    [InlineData(60, 3000, 3200, true)]
    [InlineData(1000, 3000, 3200, true)]
    [InlineData(int.MaxValue, 3000, 3200, true)]
    public void Rating_band_matches_solved_count(
        int solved,
        int minimum,
        int maximum,
        bool includeMaximum)
    {
        var band = _rules.GetRatingBand(solved);

        Assert.Equal(minimum, band.MinimumRating);
        Assert.Equal(maximum, band.MaximumRating);
        Assert.Equal(includeMaximum, band.IncludeMaximum);
    }

    [Fact]
    public void Negative_solved_count_is_rejected()
    {
        Assert.Throws<ArgumentOutOfRangeException>(
            () => _rules.GetRatingBand(-1));
    }

    [Fact]
    public void Fallback_bands_are_descending()
    {
        var bands = _rules.GetCandidateBands(15).ToArray();

        Assert.Equal(
            new[] { 1400, 1200, 1000, 800 },
            bands.Select(x => x.MinimumRating).ToArray());

        Assert.All(bands, x =>
            Assert.False(x.IncludeMaximum));
    }

    [Fact]
    public void Highest_band_falls_back_to_initial_band()
    {
        var bands = _rules.GetCandidateBands(100).ToArray();

        Assert.Equal(12, bands.Length);
        Assert.Equal(3000, bands[0].MinimumRating);
        Assert.Equal(800, bands[^1].MinimumRating);

        Assert.True(bands[0].IncludeMaximum);

        Assert.All(
            bands.Skip(1),
            x => Assert.False(x.IncludeMaximum));
    }

    [Fact]
    public void Fallback_can_be_disabled()
    {
        var rules = new RushRules(
            new RushSettings
            {
                AllowLowerRatingFallback = false
            });

        var band = Assert.Single(
            rules.GetCandidateBands(25));

        Assert.Equal(1800, band.MinimumRating);
    }

    [Fact]
    public void Initial_band_has_no_lower_fallback()
    {
        var band = Assert.Single(
            _rules.GetCandidateBands(0));

        Assert.Equal(800, band.MinimumRating);
    }

    [Theory]
    [InlineData(0, false)]
    [InlineData(1, false)]
    [InlineData(2, false)]
    [InlineData(3, true)]
    [InlineData(4, true)]
    public void Wrong_move_limit_is_enforced(
        int wrongMoves, bool expected)
    {
        var session = new RushSession
        {
            WrongMoves = wrongMoves
        };

        Assert.Equal(
            expected,
            _rules.HasReachedWrongMoveLimit(session));
    }

    [Theory]
    [InlineData(-1, false)]
    [InlineData(0, true)]
    [InlineData(1, true)]
    public void Expiration_boundary_is_inclusive(
        int offsetMilliseconds,
        bool expected)
    {
        var deadline = new DateTime(
            2026, 12, 14, 10, 0, 0,
            DateTimeKind.Utc);

        var session = new RushSession
        {
            DeadlineUtc = deadline
        };

        Assert.Equal(
            expected,
            _rules.HasExpired(
                session,
                deadline.AddMilliseconds(offsetMilliseconds)));
    }

    [Fact]
    public void Invalid_rating_step_is_rejected()
    {
        Assert.Throws<ArgumentException>(() =>
            new RushRules(new RushSettings
            {
                RatingStep = 0
            }));
    }

    [Fact]
    public void Invalid_rating_range_is_rejected()
    {
        Assert.Throws<ArgumentException>(() =>
            new RushRules(new RushSettings
            {
                MaximumRating = 800
            }));
    }

    [Fact]
    public void Non_divisible_rating_range_is_rejected()
    {
        Assert.Throws<ArgumentException>(() =>
            new RushRules(new RushSettings
            {
                MaximumRating = 3150
            }));
    }

    [Fact]
    public void Invalid_solves_per_level_is_rejected()
    {
        Assert.Throws<ArgumentException>(() =>
            new RushRules(new RushSettings
            {
                SolvesPerLevel = 0
            }));
    }

    [Fact]
    public void Invalid_wrong_move_limit_is_rejected()
    {
        Assert.Throws<ArgumentException>(() =>
            new RushRules(new RushSettings
            {
                MaximumWrongMoves = 0
            }));
    }

    [Fact]
    public void Custom_duration_settings_are_respected()
    {
        var rules = new RushRules(new RushSettings
        {
            AllowedDurationSeconds = [60, 120]
        });

        Assert.True(rules.IsAllowedDuration(60));
        Assert.True(rules.IsAllowedDuration(120));
        Assert.False(rules.IsAllowedDuration(180));
    }
}