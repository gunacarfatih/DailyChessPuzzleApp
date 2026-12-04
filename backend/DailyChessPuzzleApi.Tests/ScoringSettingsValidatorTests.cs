using DailyChessPuzzleApi.Settings;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class ScoringSettingsValidatorTests
{
    [Theory]
    [InlineData(199, true)]
    [InlineData(200, true)]
    [InlineData(201, false)]
    public void Combined_penalties_must_fit_the_available_score_range(int hintPenalty, bool valid)
    {
        var result = new ScoringSettingsValidator().Validate(null, new ScoringSettings { HintPenalty = hintPenalty });
        Assert.Equal(valid, result.Succeeded);
        if (!valid) Assert.Contains(result.Failures!, message => message.Contains("Total maximum penalties"));
    }

    [Theory]
    [InlineData(799, false)]
    [InlineData(800, false)]
    [InlineData(801, true)]
    public void Minimum_rating_factor_must_remain_positive(int scale, bool valid)
    {
        var settings = new ScoringSettings { ReferenceRating = 1600, MinimumRating = 800, RatingScale = scale };
        Assert.Equal(valid, new ScoringSettingsValidator().Validate(null, settings).Succeeded);
    }
}
