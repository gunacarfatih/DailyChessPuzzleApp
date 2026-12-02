using DailyChessPuzzleApi.Models.Games;

namespace DailyChessPuzzleApi.Services.Games;

public interface IPuzzleCacheService
{
    Task<CachedPuzzle?> GetAsync(
        int puzzleId,
        CancellationToken cancellationToken = default);

    void Invalidate(int puzzleId);
}