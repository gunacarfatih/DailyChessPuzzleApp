using DailyChessPuzzleApi.Models.Practice;

namespace DailyChessPuzzleApi.Services.Practice;

public interface IPracticeSessionStore
{
    Task<bool> CreateAsync(PracticeSession session);

    Task<PracticeSession?> GetAsync(Guid sessionId);

    Task<PracticeSession?> GetActiveAsync(
        int? userId,
        string? clientId);

    Task<PracticeOperationRecord?> GetOperationAsync(
        Guid sessionId,
        Guid operationId);

    Task<PracticeStoreResult> TryUpdateAsync(
        PracticeSession session,
        long expectedVersion,
        PracticeOperationRecord operation);
}