using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleScoringService(
    IOptions<BattleSettings> options)
{
    private BattleSettings Settings => options.Value;

    public decimal GetBaseScore(int puzzleRating)
    {
        ValidateRating(puzzleRating);

        return puzzleRating / Settings.PuzzleScoreDivisor;
    }

    public decimal GetSolvedPuzzleScore(
        int puzzleRating,
        int wrongMoves)
    {
        ArgumentOutOfRangeException.ThrowIfNegative(
            wrongMoves);

        var score = GetBaseScore(puzzleRating);

        var multiplier =
            1m - Settings.WrongMovePenaltyRatio;

        for (var i = 0; i < wrongMoves && score > 0; i++)
        {
            var next = score * multiplier;

            if (next == score)
                return 0m;

            score = next;
        }

        return Round(score);
    }

    public decimal GetSkipPenalty(int puzzleRating)
    {
        return Round(
            GetBaseScore(puzzleRating) *
            Settings.SkipPenaltyRatio);
    }

    public decimal ApplySolvedPuzzle(
        decimal currentScore,
        int puzzleRating,
        int wrongMoves)
    {
        return Round(
            currentScore +
            GetSolvedPuzzleScore(
                puzzleRating,
                wrongMoves));
    }

    public decimal ApplySkip(
        decimal currentScore,
        int puzzleRating)
    {
        return Round(
            currentScore -
            GetSkipPenalty(puzzleRating));
    }

    private decimal Round(decimal score)
    {
        return Math.Round(
            score,
            Settings.ScoreDecimalPlaces,
            MidpointRounding.AwayFromZero);
    }

    private void ValidateRating(int rating)
    {
        if (rating < Settings.MinimumPuzzleRating ||
            rating > Settings.MaximumPuzzleRating)
        {
            throw new ArgumentOutOfRangeException(
                nameof(rating));
        }
    }
}