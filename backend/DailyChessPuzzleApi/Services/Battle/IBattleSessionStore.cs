using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public interface IBattleSessionStore
{
    Task<BattleUpdateResult> CreateAsync(
        BattleSession session,
        CancellationToken cancellationToken = default);

    Task<BattleSession?> GetAsync(
        Guid matchId,
        CancellationToken cancellationToken = default);

    Task<BattleSession?> GetActiveAsync(
        int userId,
        CancellationToken cancellationToken = default);

    Task<BattleOperationRecord?> GetOperationAsync(
        Guid matchId,
        Guid operationId,
        CancellationToken cancellationToken = default);

    Task<BattleStoreResult> TryUpdateAsync(
        BattleSession session,
        long expectedVersion,
        BattleOperationRecord? operation = null,
        CancellationToken cancellationToken = default);

    Task<IReadOnlyList<Guid>> GetRecoverableAsync(
        CancellationToken cancellationToken = default);
}