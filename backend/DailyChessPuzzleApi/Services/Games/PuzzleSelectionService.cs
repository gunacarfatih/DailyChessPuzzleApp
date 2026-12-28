using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Games;

internal static class PuzzleSelectionService
{
    private const int FirstSampleSize = 64;
    private const int SecondSampleSize = 256;

    internal sealed record Candidate(int Id, int Rating);

    internal sealed class PuzzleIdBounds
    {
        public int? Minimum { get; set; }
        public int? Maximum { get; set; }
    }

    internal static int[] CreateSample(
        int minimum,
        int maximum,
        int sampleSize,
        Random random)
    {
        ArgumentNullException.ThrowIfNull(random);

        if (maximum < minimum || sampleSize <= 0)
            throw new ArgumentOutOfRangeException(nameof(sampleSize));

        var sampledIds = new HashSet<int>();

        for (int i = 0; i < sampleSize; i++)
        {
            sampledIds.Add((int)random.NextInt64(
                minimum,
                (long)maximum + 1));
        }

        return sampledIds.ToArray();
    }

    internal static async Task<Candidate?> SelectAsync(
        ApplicationDbContext context,
        IQueryable<Puzzle> candidates,
        CancellationToken cancellationToken = default,
        Random? random = null)
    {
        cancellationToken.ThrowIfCancellationRequested();

        candidates = candidates.AsNoTracking();

        if (!context.Database.IsNpgsql())
        {
            return await SelectFallbackAsync(
                candidates,
                cancellationToken);
        }

        var bounds = await context.Database
            .SqlQueryRaw<PuzzleIdBounds>(
                """
                SELECT
                    MIN("Id") AS "Minimum",
                    MAX("Id") AS "Maximum"
                FROM "Puzzles"
                """)
            .SingleAsync(cancellationToken);

        if (!bounds.Minimum.HasValue ||
            !bounds.Maximum.HasValue)
        {
            return null;
        }

        long range =
            (long)bounds.Maximum.Value -
            bounds.Minimum.Value + 1;

        if (range <= SecondSampleSize)
        {
            return await SelectFallbackAsync(
                candidates,
                cancellationToken);
        }

        random ??= Random.Shared;

        foreach (int size in new[]
                 { FirstSampleSize, SecondSampleSize })
        {
            cancellationToken.ThrowIfCancellationRequested();

            var ids = CreateSample(
                bounds.Minimum.Value,
                bounds.Maximum.Value,
                size,
                random);

            var candidate = await candidates
                .Where(p => ids.Contains(p.Id))
                .OrderBy(p => EF.Functions.Random())
                .Select(p => new Candidate(p.Id, p.Rating))
                .FirstOrDefaultAsync(cancellationToken);

            if (candidate is not null)
                return candidate;
        }

        return await SelectFallbackAsync(
            candidates,
            cancellationToken);
    }

    private static Task<Candidate?> SelectFallbackAsync(
        IQueryable<Puzzle> candidates,
        CancellationToken cancellationToken)
    {
        return candidates
            .OrderBy(p => EF.Functions.Random())
            .Select(p => new Candidate(p.Id, p.Rating))
            .FirstOrDefaultAsync(cancellationToken);
    }
}
