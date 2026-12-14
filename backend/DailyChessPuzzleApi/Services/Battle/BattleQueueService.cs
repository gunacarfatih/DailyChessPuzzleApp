using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleQueueService(
    IBattleQueueStore queue,
    IBattleSessionStore sessions,
    BattleProfileService profiles,
    IOptions<BattleSettings> options)
{
    public async Task<BattleQueueResult> EnqueueAsync(
        int userId,
        int durationSeconds,
        CancellationToken cancellationToken = default)
    {
        if (!options.Value.AllowedDurationSeconds
            .Contains(durationSeconds))
        {
            throw new AppException(
                400, "BATTLE_INVALID_DURATION");
        }

        if (await sessions.GetActiveAsync(
                userId,
                cancellationToken) is not null)
        {
            throw new AppException(
                409, "BATTLE_ALREADY_IN_MATCH");
        }

        var rating = await profiles.GetRatingAsync(
            userId,
            cancellationToken);

        return await queue.EnqueueAsync(
            userId,
            rating,
            durationSeconds,
            cancellationToken);
    }

    public Task<BattleQueueEntry?> GetAsync(
        int userId,
        CancellationToken cancellationToken = default)
    {
        return queue.GetAsync(
            userId,
            cancellationToken);
    }

    public Task<BattleQueueStatus> CancelAsync(
        int userId,
        Guid ticketId,
        CancellationToken cancellationToken = default)
    {
        return queue.CancelAsync(
            userId,
            ticketId,
            cancellationToken);
    }
}