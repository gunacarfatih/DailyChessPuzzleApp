
using DailyChessPuzzleApi.Models.Games;

namespace DailyChessPuzzleApi.Services.Games;

public interface IGameSessionStore
{
    Task<GameSession?> GetAsync(
        GameSessionType type,
        int sessionId);

    Task<bool> CreateAsync(
        GameSession session);

    Task<GameSessionUpdateResult> TryUpdateAsync(
        GameSession session,
        long expectedVersion);

    Task<GameSessionOperationRecord?> GetOperationAsync(
        GameSessionType type,
        int sessionId,
        Guid operationId);

    Task<GameSessionOperationResult> TryApplyOperationAsync(
        GameSession session,
        long expectedVersion,
        GameSessionOperation operation,
        string responseJson);
}
