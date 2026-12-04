
using DailyChessPuzzleApi.Models.Games;

namespace DailyChessPuzzleApi.Services.Games;

public interface IGameSessionStore
{
    Task<GameSession?> GetAsync(
        GameSessionType type,
        int sessionId);

    IAsyncEnumerable<GameSession> GetUnfinalizedAsync(CancellationToken cancellationToken = default);

    Task<int?> GetBonusSessionIdAsync(int userId, DateOnly puzzleDate);

    Task RememberBonusSessionAsync(GameSession session);

    Task<bool> CreateAsync(
        GameSession session);

    Task<GameSessionUpdateResult> TryUpdateAsync(
        GameSession session,
        long expectedVersion);

    Task<GameSessionOperationRecord?> GetOperationAsync(
        GameSessionType type,
        int sessionId,
        Guid operationId,
        int? userId,
        string? clientId);

    Task<GameSessionOperationResult> TryApplyOperationAsync(
        GameSession session,
        long expectedVersion,
        GameSessionOperation operation,
        string responseJson);
}
