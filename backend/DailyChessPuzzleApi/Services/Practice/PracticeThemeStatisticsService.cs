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
            .Select(x => new
            {
                x.Themes,
                x.Outcome,
                x.WrongMoves,
                x.CorrectMoves,
                x.HintCount
            });

        await foreach (var attempt in query
            .AsAsyncEnumerable()
            .WithCancellation(cancellationToken))
        {
            foreach (var theme in attempt.Themes
                .Split(
                    ' ',
                    StringSplitOptions.RemoveEmptyEntries)
                .Distinct(StringComparer.Ordinal))
            {
                if (!PracticeThemeCatalog.TryNormalize(
                    theme, out var normalized))
                {
                    continue;
                }

                if (!counters.TryGetValue(
                    normalized, out var counter))
                {
                    counter = new Counter();
                    counters.Add(normalized, counter);
                }

                counter.Attempts++;
                counter.Correct += attempt.CorrectMoves;
                counter.Wrong += attempt.WrongMoves;

                if (attempt.Outcome ==
                    PracticePuzzleOutcome.Solved)
                {
                    counter.Solved++;

                    if (attempt.WrongMoves == 0 &&
                        attempt.HintCount == 0)
                    {
                        counter.Perfect++;
                    }
                }
            }
        }

        return counters.Select(x =>
        {
            var c = x.Value;
            var moves = c.Correct + c.Wrong;

            return new PracticeThemeStatsResponse(
                x.Key,
                c.Attempts,
                c.Solved,
                c.Perfect,
                Math.Round(
                    100.0 * c.Solved / c.Attempts, 2),
                moves == 0
                    ? 0
                    : Math.Round(
                        100.0 * c.Correct / moves, 2));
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