namespace DailyChessPuzzleApi.Services.Rush;

public interface IRushPuzzleSelector
{
    Task<int?> SelectNextAsync(
        int solvedCount,
        IReadOnlyCollection<int> usedPuzzleIds,
        DateOnly puzzleDate,
        CancellationToken cancellationToken = default);
}