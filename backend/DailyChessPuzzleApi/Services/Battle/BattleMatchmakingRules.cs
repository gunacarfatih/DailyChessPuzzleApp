using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleMatchmakingRules(
    IOptions<BattleSettings> options)
{
    public int GetRatingRange(TimeSpan waitingTime)
    {
        if (waitingTime < TimeSpan.Zero)
        {
            throw new ArgumentOutOfRangeException(
                nameof(waitingTime));
        }

        var settings = options.Value;

        var steps = Math.Floor(
            waitingTime.TotalSeconds /
            settings.MatchmakingExpansionSeconds);

        return (int)Math.Min(
            settings.MaximumMatchmakingRatingRange,
            settings.InitialMatchmakingRatingRange +
            steps * settings.MatchmakingRatingRangeStep);
    }

    public bool CanMatch(
        int firstRating,
        TimeSpan firstWaitingTime,
        int secondRating,
        TimeSpan secondWaitingTime)
    {
        var difference = Math.Abs(
            (long)firstRating - secondRating);

        var allowedRange = Math.Min(
            GetRatingRange(firstWaitingTime),
            GetRatingRange(secondWaitingTime));

        return difference <= allowedRange;
    }
}