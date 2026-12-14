using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class RedisBattleQueueStore
{
    public async Task<IReadOnlyList<BattleQueueEntry>>
        GetCandidatesAsync(
            int durationSeconds,
            int limit = 100,
            CancellationToken cancellationToken = default)
    {
        if (limit < 1 || limit > 500)
        {
            throw new ArgumentOutOfRangeException(
                nameof(limit));
        }

        cancellationToken.ThrowIfCancellationRequested();

        var queueKey = BattleRedisKeys.Queue(
            _prefix,
            durationSeconds);

        var members = await _database
            .SortedSetRangeByRankAsync(
                queueKey,
                0,
                limit - 1);

        var candidates = new List<BattleQueueEntry>();

        foreach (var member in members)
        {
            cancellationToken.ThrowIfCancellationRequested();

            if (!int.TryParse(
                member.ToString(),
                out var userId))
            {
                await _database.SortedSetRemoveAsync(
                    queueKey,
                    member);

                continue;
            }

            var entry = await GetAsync(
                userId,
                cancellationToken);

            if (entry is null ||
                entry.DurationSeconds != durationSeconds)
            {
                await _database.ScriptEvaluateAsync(
                    BattleQueueScripts.Cleanup,
                    [
                        BattleRedisKeys.QueueTicket(
                            _prefix, userId),
                        queueKey
                    ],
                    [
                        UserKey(userId),
                        durationSeconds
                    ]);

                continue;
            }

            candidates.Add(entry);
        }

        return candidates;
    }
}