using DailyChessPuzzleApi.Settings;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class ScoringSettingsValidatorTests
{
    private readonly ScoringSettingsValidator _validator = new();

    [Fact]
    public void Default_settings_are_valid()
    {
        var result = _validator.Validate(
            null,
            new ScoringSettings());

        Assert.True(result.Succeeded);
    }

    [Theory]
    [InlineData(-1, false)]
    [InlineData(0, true)]
    [InlineData(1, false)]
    [InlineData(100, false)]
    public void Minimum_successful_score_must_be_zero(
        int minimumScore,
        bool valid)
    {
        var settings = new ScoringSettings
        {
            MinimumSuccessfulScore = minimumScore
        };

        var result = _validator.Validate(null, settings);

        Assert.Equal(valid, result.Succeeded);

        if (!valid)
        {
            Assert.Contains(
                result.Failures!,
                message => message.Contains(
                    "MinimumSuccessfulScore"));
        }
    }

    [Theory]
    [InlineData(-1, false)]
    [InlineData(0, false)]
    [InlineData(1, true)]
    [InlineData(75, true)]
    [InlineData(1000, true)]
    public void Hint_penalty_coefficient_must_be_positive(
        int coefficient,
        bool valid)
    {
        var settings = new ScoringSettings
        {
            HintPenaltyCoefficient = coefficient
        };

        var result = _validator.Validate(null, settings);

        Assert.Equal(valid, result.Succeeded);

        if (!valid)
        {
            Assert.Contains(
                result.Failures!,
                message => message.Contains(
                    "HintPenaltyCoefficient"));
        }
    }

    [Theory]
    [InlineData(-1, false)]
    [InlineData(0, false)]
    [InlineData(1, true)]
    [InlineData(500, true)]
    [InlineData(2000, true)]
    public void Hint_ratio_penalty_coefficient_must_be_positive(
        int coefficient,
        bool valid)
    {
        var settings = new ScoringSettings
        {
            HintRatioPenaltyCoefficient = coefficient
        };

        var result = _validator.Validate(null, settings);

        Assert.Equal(valid, result.Succeeded);

        if (!valid)
        {
            Assert.Contains(
                result.Failures!,
                message => message.Contains(
                    "HintRatioPenaltyCoefficient"));
        }
    }

    [Fact]
    public void Penalty_coefficients_can_exceed_maximum_score()
    {
        var settings = new ScoringSettings
        {
            MaximumScore = 1000m,
            TimePenaltyCoefficient = 1500m,
            WrongMovePenaltyCoefficient = 1500m,
            HintPenaltyCoefficient = 1500m,
            HintRatioPenaltyCoefficient = 1500m
        };

        var result = _validator.Validate(null, settings);

        Assert.True(result.Succeeded);
    }

    [Theory]
    [InlineData(799, false)]
    [InlineData(800, false)]
    [InlineData(801, true)]
    public void Minimum_rating_factor_must_remain_positive(
        int scale,
        bool valid)
    {
        var settings = new ScoringSettings
        {
            ReferenceRating = 1600,
            MinimumRating = 800,
            RatingScale = scale
        };

        var result = _validator.Validate(null, settings);

        Assert.Equal(valid, result.Succeeded);
    }
}
