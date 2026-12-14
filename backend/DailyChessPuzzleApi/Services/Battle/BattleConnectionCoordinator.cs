using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleConnectionCoordinator(
    IBattleSessionStore sessions,
    IBattleHeartbeatStore heartbeats,
    BattleConnectionService connections,
    BattleCompletionService completion,
    IBattleNotificationPublisher notifications)
{
    public async Task HeartbeatAsync(
        Guid matchId,
        int userId,
        string connectionId,
        CancellationToken cancellationToken = default)
    {
        var session = await sessions.GetAsync(
            matchId,
            cancellationToken);

        if (session is null ||
            (session.PlayerA.UserId != userId &&
             session.PlayerB.UserId != userId))
        {
            throw new AppException(
                404, "BATTLE_MATCH_NOT_FOUND");
        }

        if (session.Status is
            BattleMatchStatus.Completed or
            BattleMatchStatus.Cancelled)
        {
            return;
        }

        await heartbeats.TouchAsync(
            matchId,
            userId,
            connectionId,
            cancellationToken);

        await SynchronizeAsync(
            matchId,
            cancellationToken);
    }

    public async Task DisconnectAsync(
        Guid matchId,
        int userId,
        string connectionId,
        CancellationToken cancellationToken = default)
    {
        await heartbeats.RemoveAsync(
            matchId,
            userId,
            connectionId,
            cancellationToken);

        await SynchronizeAsync(
            matchId,
            cancellationToken);
    }

    public async Task<bool> SynchronizeAsync(
        Guid matchId,
        CancellationToken cancellationToken = default)
    {
        for (var attempt = 0; attempt < 8; attempt++)
        {
            var session = await sessions.GetAsync(
                matchId,
                cancellationToken);

            if (session is null ||
                session.Status != BattleMatchStatus.Active)
            {
                return false;
            }

            var firstConnected =
                await heartbeats.IsConnectedAsync(
                    matchId,
                    session.PlayerA.UserId,
                    cancellationToken);

            var secondConnected =
                await heartbeats.IsConnectedAsync(
                    matchId,
                    session.PlayerB.UserId,
                    cancellationToken);

            var now = DateTime.UtcNow;

            // Resolve already expired deadlines before
            // allowing a late reconnect.
            var changed = completion.TryComplete(
                session, now);

            if (session.Status == BattleMatchStatus.Active)
            {
                changed |= SynchronizePlayer(
                    session,
                    session.PlayerA,
                    firstConnected,
                    now);

                changed |= SynchronizePlayer(
                    session,
                    session.PlayerB,
                    secondConnected,
                    now);

                changed |= completion.TryComplete(
                    session, now);
            }

            if (!changed)
                return false;

            var expectedVersion = session.Version++;

            var result = await sessions.TryUpdateAsync(
                session,
                expectedVersion,
                cancellationToken: cancellationToken);

            if (result.Result == BattleUpdateResult.Success)
            {
                await notifications.PublishAsync(
                    session,
                    cancellationToken);

                return true;
            }

            if (result.Result !=
                BattleUpdateResult.VersionConflict)
            {
                return false;
            }
        }

        return false;
    }

    private bool SynchronizePlayer(
        BattleSession session,
        BattlePlayerState player,
        bool hasConnection,
        DateTime nowUtc)
    {
        if (hasConnection)
        {
            return connections.Reconnect(
                session,
                player.UserId,
                nowUtc);
        }

        return connections.Disconnect(
            session,
            player.UserId,
            nowUtc);
    }
}