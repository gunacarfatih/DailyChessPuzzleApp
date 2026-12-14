using DailyChessPuzzleApi.Models.Practice;

namespace DailyChessPuzzleApi.Services.Practice;

public interface IPracticeAttemptRecovery
{
    IAsyncEnumerable<PracticeSession> GetPendingAsync(
        CancellationToken cancellationToken = default);

    Task AcknowledgeAsync(
        Guid sessionId,
        IReadOnlyCollection<Guid> attemptIds);
}