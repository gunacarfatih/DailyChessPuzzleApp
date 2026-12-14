using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public interface IBattlePuzzleSelector
{
    Task<BattlePuzzleEntry?> SelectNextAsync(
        int position,
        IReadOnlyCollection<int> usedPuzzleIds,
        DateOnly puzzleDate,
        CancellationToken cancellationToken = default);
}