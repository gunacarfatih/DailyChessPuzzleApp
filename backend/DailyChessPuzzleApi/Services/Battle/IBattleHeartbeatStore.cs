namespace DailyChessPuzzleApi.Services.Battle;

public interface IBattleHeartbeatStore
{
    Task TouchAsync(
        Guid matchId,
        int userId,
        string connectionId,
        CancellationToken cancellationToken = default);

    Task RemoveAsync(
        Guid matchId,
        int userId,
        string connectionId,
        CancellationToken cancellationToken = default);

    Task<bool> IsConnectedAsync(
        Guid matchId,
        int userId,
        CancellationToken cancellationToken = default);
}