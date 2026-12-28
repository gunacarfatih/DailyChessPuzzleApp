using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Practice;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Practice;

public sealed class PracticePuzzleSelector(
    ApplicationDbContext context,
    PracticeRules rules)
    : IPracticePuzzleSelector
{
    public async Task<int?> SelectNextAsync(
        PracticeDifficulty? difficulty,
        IReadOnlyCollection<string> themes,
        IReadOnlyCollection<int> usedPuzzleIds,
        DateOnly puzzleDate,
        CancellationToken cancellationToken = default)
    {
        var band = rules.GetRatingBand(difficulty);
        var excludedIds = usedPuzzleIds.ToArray();

        var query = context.Puzzles
            .AsNoTracking()
            .Where(p =>
                p.IsActive &&
                p.Rating >= band.MinimumRating &&
                p.Rating <= band.MaximumRating &&
                !excludedIds.Contains(p.Id) &&
                !context.DailyPuzzles.Any(d =>
                    d.PuzzleId == p.Id &&
                    d.PuzzleDate == puzzleDate) &&
                !context.BonusPuzzleAssignments.Any(b =>
                    b.PuzzleId == p.Id &&
                    b.PuzzleDate == puzzleDate &&
                    !b.IsCompleted));

        foreach (var theme in themes)
        {
            var token = " " + theme + " ";

            query = query.Where(p =>
                (" " + p.Themes + " ").Contains(token));
        }

        var selected = await PuzzleSelectionService.SelectAsync(
            context,
            query,
            cancellationToken);

        return selected?.Id;
    }
}