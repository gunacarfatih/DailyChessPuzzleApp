using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Games;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattlePuzzleSelector(
    ApplicationDbContext context,
    BattleDifficultyService difficulty,
    IPuzzleCacheService puzzleCache)
    : IBattlePuzzleSelector
{
    public async Task<BattlePuzzleEntry?> SelectNextAsync(
        int position,
        IReadOnlyCollection<int> usedPuzzleIds,
        DateOnly puzzleDate,
        CancellationToken cancellationToken = default)
    {
        ArgumentOutOfRangeException.ThrowIfNegative(position);

        var band = difficulty.GetRatingBand(position);

        var excludedIds = usedPuzzleIds
            .Distinct()
            .ToList();

        var query = context.Puzzles
            .AsNoTracking()
            .Where(p =>
                p.IsActive &&
                p.Rating >= band.MinimumRating &&
                (band.IncludeMaximum
                    ? p.Rating <= band.MaximumRating
                    : p.Rating < band.MaximumRating) &&
                !context.DailyPuzzles.Any(d =>
                    d.PuzzleDate == puzzleDate &&
                    d.PuzzleId == p.Id) &&
                !context.BonusPuzzleAssignments.Any(b =>
                    b.PuzzleDate == puzzleDate &&
                    !b.IsCompleted &&
                    b.PuzzleId == p.Id));

        for (var attempt = 0; attempt < 32; attempt++)
        {
            var candidate = await query
                .Where(p => !excludedIds.Contains(p.Id))
                .OrderBy(p => EF.Functions.Random())
                .Select(p => new
                {
                    p.Id,
                    p.Rating
                })
                .FirstOrDefaultAsync(cancellationToken);

            if (candidate is null)
                return null;

            var puzzle = await puzzleCache.GetAsync(
                candidate.Id,
                cancellationToken);

            if (puzzle is not null &&
                puzzle.IsActive &&
                puzzle.Moves.Length >= 2 &&
                puzzle.Moves.Length % 2 == 0 &&
                puzzle.Rating == candidate.Rating)
            {
                return new BattlePuzzleEntry(
                    position,
                    candidate.Id,
                    candidate.Rating);
            }

            excludedIds.Add(candidate.Id);
        }

        return null;
    }
}