using DailyChessPuzzleApi.Models.Practice;

namespace DailyChessPuzzleApi.Services.Practice;

public interface IPracticePuzzleSelector
{
    Task<int?> SelectNextAsync(
        PracticeDifficulty? difficulty,
        IReadOnlyCollection<string> themes,
        IReadOnlyCollection<int> usedPuzzleIds,
        DateOnly puzzleDate,
        CancellationToken cancellationToken = default);
}