using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Practice;
using DailyChessPuzzleApi.Models.Practice;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Practice;

public sealed class PracticeThemeStatisticsService(
    ApplicationDbContext context)
{
    public async Task<IReadOnlyList<PracticeThemeStatsResponse>>
        GetAsync(
            int userId,
            CancellationToken cancellationToken = default)
    {
        var counters = new Dictionary<string, Counter>(
            StringComparer.Ordinal);

        var query = context.PracticeAttempts
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .GroupBy(x => x.Themes)
            .Select(group => new
            {
                Themes = group.Key,

                Attempts = group.Count(),

                Solved = group.Count(x =>
                    x.Outcome ==
                        PracticePuzzleOutcome.Solved),

                Perfect = group.Count(x =>
                    x.Outcome ==
                        PracticePuzzleOutcome.Solved &&
                    x.WrongMoves == 0 &&
                    x.HintCount == 0),

                Correct = group.Sum(x =>
                    (long)x.CorrectMoves),

                Wrong = group.Sum(x =>
                    (long)x.WrongMoves)
            });

        await foreach (var aggregate in query
            .AsAsyncEnumerable()
            .WithCancellation(cancellationToken))
        {
            var normalizedThemes = new HashSet<string>(
                StringComparer.Ordinal);

            foreach (var theme in aggregate.Themes.Split(
                ' ',
                StringSplitOptions.RemoveEmptyEntries))
            {
                if (PracticeThemeCatalog.TryNormalize(
                    theme,
                    out var normalized))
                {
                    normalizedThemes.Add(normalized);
                }
            }

            foreach (var normalized in normalizedThemes)
            {
                if (!counters.TryGetValue(
                    normalized,
                    out var counter))
                {
                    counter = new Counter();

                    counters.Add(
                        normalized,
                        counter);
                }

                counter.Attempts += aggregate.Attempts;
                counter.Solved += aggregate.Solved;
                counter.Perfect += aggregate.Perfect;
                counter.Correct += aggregate.Correct;
                counter.Wrong += aggregate.Wrong;
            }
        }

        return counters.Select(item =>
        {
            var counter = item.Value;

            var moves =
                counter.Correct + counter.Wrong;

            return new PracticeThemeStatsResponse(
                item.Key,
                counter.Attempts,
                counter.Solved,
                counter.Perfect,
                counter.Attempts == 0
                    ? 0
                    : Math.Round(
                        100.0 * counter.Solved /
                        counter.Attempts,
                        2),
                moves == 0
                    ? 0
                    : Math.Round(
                        100.0 * counter.Correct /
                        moves,
                        2));
        })
        .OrderByDescending(x => x.Attempts)
        .ThenBy(x => x.Theme, StringComparer.Ordinal)
        .ToArray();
    }

    private sealed class Counter
    {
        public int Attempts;
        public int Solved;
        public int Perfect;
        public long Correct;
        public long Wrong;
    }
}
