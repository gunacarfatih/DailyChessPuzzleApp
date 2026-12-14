using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class BattleService
{
    public async Task<BattleSessionResponse> ReadyAsync(
        int userId,
        Guid matchId,
        CancellationToken cancellationToken = default)
    {
        for (var attempt = 0;
            attempt < MaximumRetries;
            attempt++)
        {
            var session = await GetOwnedAsync(
                userId,
                matchId,
                cancellationToken);

            if (session.Status != BattleMatchStatus.Waiting)
            {
                return await GetAsync(
                    userId,
                    matchId,
                    cancellationToken);
            }

            var player = engine.GetPlayer(
                session, userId);

            if (!await heartbeats.IsConnectedAsync(
                matchId,
                userId,
                cancellationToken))
            {
                throw new AppException(
                    409, "BATTLE_HEARTBEAT_REQUIRED");
            }

            player.IsReady = true;

            session.PlayerA.IsConnected =
                await heartbeats.IsConnectedAsync(
                    matchId,
                    session.PlayerA.UserId,
                    cancellationToken);

            session.PlayerB.IsConnected =
                await heartbeats.IsConnectedAsync(
                    matchId,
                    session.PlayerB.UserId,
                    cancellationToken);

            if (session.PlayerA.IsReady &&
                session.PlayerB.IsReady &&
                session.PlayerA.IsConnected &&
                session.PlayerB.IsConnected)
            {
                var now = DateTime.UtcNow;

                session.Status =
                    BattleMatchStatus.Active;

                session.StartedAtUtc = now;

                session.DeadlineUtc = now.AddSeconds(
                    session.DurationSeconds);
            }

            var expectedVersion = session.Version++;

            var result = await store.TryUpdateAsync(
                session,
                expectedVersion,
                cancellationToken: cancellationToken);

            if (result.Result == BattleUpdateResult.Success)
            {
                await notifications.PublishAsync(
                    session,
                    cancellationToken);

                return await responses.CreateAsync(
                    session,
                    userId,
                    cancellationToken: cancellationToken);
            }

            if (result.Result !=
                BattleUpdateResult.VersionConflict)
            {
                throw StoreException(result.Result);
            }
        }

        throw new AppException(
            409, "BATTLE_VERSION_CONFLICT");
    }
}