using DailyChessPuzzleApi.Models.Rush;

namespace DailyChessPuzzleApi.Services.Rush;

public interface IRushSessionStore
{
    Task<bool> CreateAsync(RushSession session);

    Task<RushSession?> GetAsync(Guid sessionId);

    Task<RushSession?> GetActiveAsync(
        int? userId,
        string? clientId);

    Task<RushOperationRecord?> GetOperationAsync(
        Guid sessionId,
        Guid operationId);

    Task<RushStoreResult> TryUpdateAsync(
        RushSession session,
        long expectedVersion,
        RushOperationRecord? operation = null);

    IAsyncEnumerable<RushSession> GetRecoverableAsync(
        CancellationToken cancellationToken = default);
}