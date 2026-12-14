using DailyChessPuzzleApi.DTOs.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public interface IBattleService
{
    Task<BattleSessionResponse?> GetActiveAsync(
        int userId,
        CancellationToken cancellationToken = default);

    Task<BattleSessionResponse> GetAsync(
        int userId,
        Guid matchId,
        CancellationToken cancellationToken = default);

    Task<BattleSessionResponse> ReadyAsync(
        int userId,
        Guid matchId,
        CancellationToken cancellationToken = default);

    Task<BattleSessionResponse> ApplyAsync(
        int userId,
        Guid matchId,
        BattleActionRequest request,
        CancellationToken cancellationToken = default);
}