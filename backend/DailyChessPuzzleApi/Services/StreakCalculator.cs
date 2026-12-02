
using DailyChessPuzzleApi.Models;

namespace DailyChessPuzzleApi.Services;

public sealed record StreakResult(
    int CurrentStreak,
    int BestStreak,
    DateOnly? LastSolvedOn,
    int MilestoneXp,
    int LatestStreak);

public static class StreakCalculator
{
    public static StreakResult Calculate(
        IEnumerable<ProfileProgress> rows,
        DateOnly today)
    {
        ArgumentNullException.ThrowIfNull(rows);

        var dates = rows
            .Where(x =>
                x.Kind == "daily" &&
                x.PlayedOn <= today)
            .Select(x => x.PlayedOn)
            .Distinct()
            .Order()
            .ToArray();

        if (dates.Length == 0)
        {
            return new StreakResult(
                CurrentStreak: 0,
                BestStreak: 0,
                LastSolvedOn: null,
                MilestoneXp: 0,
                LatestStreak: 0);
        }

        var best = 1;
        var run = 1;

        for (var i = 1; i < dates.Length; i++)
        {
            run = dates[i].DayNumber
                  - dates[i - 1].DayNumber == 1
                ? run + 1
                : 1;

            best = Math.Max(best, run);
        }

        var lastSolvedOn = dates[^1];

        var current =
            today.DayNumber - lastSolvedOn.DayNumber <= 1
                ? run
                : 0;

        return new StreakResult(
            CurrentStreak: current,
            BestStreak: best,
            LastSolvedOn: lastSolvedOn,
            MilestoneXp: CalculateMilestoneXp(best),
            LatestStreak: run);
    }

    public static int CalculateMilestoneXp(int bestStreak)
    {
        ArgumentOutOfRangeException.ThrowIfNegative(
            bestStreak);

        return (bestStreak >= 7 ? 100 : 0)
             + (bestStreak >= 30 ? 500 : 0);
    }
}
