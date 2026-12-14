using System.Text.Json;
using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class RedisBattleQueueStore
{
    public async Task<BattleQueueStatus> TryMatchAsync(
        BattleQueueEntry first,
        BattleQueueEntry second,
        BattleSession session,
        CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();

        if (first.UserId == second.UserId ||
            first.DurationSeconds != second.DurationSeconds ||
            session.Id == Guid.Empty ||
            session.PlayerA.UserId != first.UserId ||
            session.PlayerB.UserId != second.UserId ||
            session.DurationSeconds != first.DurationSeconds)
        {
            return BattleQueueStatus.Conflict;
        }

        var settings = battleSettings.Value;

        var result = await _database.ScriptEvaluateAsync(
            BattleQueueScripts.Match,
            [
                BattleRedisKeys.QueueTicket(
                    _prefix, first.UserId),

                BattleRedisKeys.QueueTicket(
                    _prefix, second.UserId),

                BattleRedisKeys.Player(
                    _prefix, first.UserId),

                BattleRedisKeys.Player(
                    _prefix, second.UserId),

                BattleRedisKeys.Session(
                    _prefix, session.Id),

                BattleRedisKeys.Queue(
                    _prefix, first.DurationSeconds),

                BattleRedisKeys.Recoverable(_prefix)
            ],
            [
                first.TicketId.ToString("D"),
                second.TicketId.ToString("D"),
                JsonSerializer.Serialize(session, Json),
                session.Id.ToString("N"),
                UserKey(first.UserId),
                UserKey(second.UserId),
                settings.InitialMatchmakingRatingRange,
                settings.MaximumMatchmakingRatingRange,
                settings.MatchmakingRatingRangeStep,
                settings.MatchmakingExpansionSeconds * 1000L
            ]);

        return (BattleQueueStatus)(int)result;
    }
}