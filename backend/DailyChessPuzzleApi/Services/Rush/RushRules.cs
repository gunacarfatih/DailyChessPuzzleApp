using DailyChessPuzzleApi.Models.Rush;
using DailyChessPuzzleApi.Settings;

namespace DailyChessPuzzleApi.Services.Rush;

public sealed class RushRules
{
    private readonly RushSettings _settings;

    public RushRules(RushSettings settings)
    {
        ArgumentNullException.ThrowIfNull(settings);

        if (settings.InitialRating < 0 ||
            settings.RatingStep <= 0 ||
            settings.SolvesPerLevel <= 0 ||
            settings.MaximumWrongMoves <= 0 ||
            settings.MaximumWrongMovesFiveMinutes <= 0 ||
            settings.MaximumRating <= settings.InitialRating ||
            (settings.MaximumRating - settings.InitialRating)
                % settings.RatingStep != 0)
        {
            throw new ArgumentException("Invalid Rush settings.");
        }

        _settings = settings;
    }

    public bool IsAllowedDuration(int seconds)
        => _settings.AllowedDurationSeconds.Contains(seconds);

    public RushRatingBand GetRatingBand(int solvedCount)
    {
        ArgumentOutOfRangeException.ThrowIfNegative(solvedCount);

        int maximumLevel =
            (_settings.MaximumRating - _settings.InitialRating)
            / _settings.RatingStep - 1;

        int level = Math.Min(
            solvedCount / _settings.SolvesPerLevel,
            maximumLevel);

        int minimum =
            _settings.InitialRating + level * _settings.RatingStep;

        int maximum = minimum + _settings.RatingStep;

        return new RushRatingBand(
            minimum,
            maximum,
            maximum == _settings.MaximumRating);
    }

    public IEnumerable<RushRatingBand> GetCandidateBands(
        int solvedCount)
    {
        var target = GetRatingBand(solvedCount);

        yield return target;

        if (!_settings.AllowLowerRatingFallback)
            yield break;

        for (int minimum =
                target.MinimumRating - _settings.RatingStep;
             minimum >= _settings.InitialRating;
             minimum -= _settings.RatingStep)
        {
            yield return new RushRatingBand(
                minimum,
                minimum + _settings.RatingStep,
                false);
        }
    }

    public bool HasExpired(
        RushSession session,
        DateTime nowUtc)
        => nowUtc >= session.DeadlineUtc;

    public bool HasReachedWrongMoveLimit(
        RushSession session)
        => session.WrongMoves >= GetMaximumWrongMoves(session.DurationSeconds);

    public int GetMaximumWrongMoves(int durationSeconds)
        => durationSeconds == 300
            ? _settings.MaximumWrongMovesFiveMinutes
            : _settings.MaximumWrongMoves;
}