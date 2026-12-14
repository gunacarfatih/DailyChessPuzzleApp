using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleDifficultyService(
    IOptions<BattleSettings> options)
{
    public BattleRatingBand GetRatingBand(
        int puzzlePosition)
    {
        ArgumentOutOfRangeException.ThrowIfNegative(
            puzzlePosition);

        var settings = options.Value;

        var level =
            puzzlePosition / settings.PuzzlesPerLevel;

        var highestBandStart =
            settings.MaximumPuzzleRating -
            settings.PuzzleRatingStep;

        var minimum = (int)Math.Min(
            highestBandStart,
            settings.MinimumPuzzleRating +
            (long)level * settings.PuzzleRatingStep);

        var maximum = Math.Min(
            minimum + settings.PuzzleRatingStep,
            settings.MaximumPuzzleRating);

        return new BattleRatingBand(
            minimum,
            maximum,
            maximum == settings.MaximumPuzzleRating);
    }
}