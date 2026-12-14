using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public interface IBattleQueueStore
{
    Task<BattleQueueResult> EnqueueAsync(
        int userId,
        int rating,
        int durationSeconds,
        CancellationToken cancellationToken = default);

    Task<BattleQueueEntry?> GetAsync(
        int userId,
        CancellationToken cancellationToken = default);

    Task<BattleQueueStatus> CancelAsync(
        int userId,
        Guid ticketId,
        CancellationToken cancellationToken = default);

    Task<IReadOnlyList<BattleQueueEntry>> GetCandidatesAsync(
        int durationSeconds,
        int limit = 100,
        CancellationToken cancellationToken = default);

    Task<BattleQueueStatus> TryMatchAsync(
        BattleQueueEntry first,
        BattleQueueEntry second,
        BattleSession session,
        CancellationToken cancellationToken = default);
}