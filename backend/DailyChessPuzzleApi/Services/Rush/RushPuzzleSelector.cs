using DailyChessPuzzleApi.Data;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Rush;

public sealed class RushPuzzleSelector : IRushPuzzleSelector
{
    private readonly ApplicationDbContext _context;
    private readonly RushRules _rules;

    public RushPuzzleSelector(
        ApplicationDbContext context,
        RushRules rules)
    {
        _context = context;
        _rules = rules;
    }

    public async Task<int?> SelectNextAsync(
        int solvedCount,
        IReadOnlyCollection<int> usedPuzzleIds,
        DateOnly puzzleDate,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(usedPuzzleIds);

        var excludedIds = usedPuzzleIds
            .Distinct()
            .ToArray();

        foreach (var band in _rules.GetCandidateBands(solvedCount))
        {
            cancellationToken.ThrowIfCancellationRequested();

            int minimum = band.MinimumRating;
            int maximum = band.MaximumRating;
            bool includeMaximum = band.IncludeMaximum;

            var candidates = _context.Puzzles
                .AsNoTracking()
                .Where(p =>
                    p.IsActive &&
                    p.Rating >= minimum &&
                    (p.Rating < maximum ||
                        (includeMaximum && p.Rating == maximum)) &&
                    !excludedIds.Contains(p.Id) &&
                    !_context.DailyPuzzles.Any(d =>
                        d.PuzzleDate == puzzleDate &&
                        d.PuzzleId == p.Id) &&
                    !_context.BonusPuzzleAssignments.Any(b =>
                        b.PuzzleDate == puzzleDate &&
                        !b.IsCompleted &&
                        b.PuzzleId == p.Id));

            var selectedId = await candidates
                .OrderBy(p => EF.Functions.Random())
                .Select(p => (int?)p.Id)
                .FirstOrDefaultAsync(cancellationToken);

            if (selectedId.HasValue)
                return selectedId;
        }

        return null;
    }
}