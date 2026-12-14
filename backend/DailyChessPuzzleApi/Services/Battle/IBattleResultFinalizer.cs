namespace DailyChessPuzzleApi.Services.Battle;

public interface IBattleResultFinalizer
{
    Task<bool> FinalizeAsync(
        Guid matchId,
        CancellationToken cancellationToken = default);
}