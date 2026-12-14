using Microsoft.EntityFrameworkCore;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleRecoveryWorker(
    IServiceScopeFactory scopes,
    IOptions<BattleSettings> options,
    ILogger<BattleRecoveryWorker> logger)
    : BackgroundService
{
    protected override async Task ExecuteAsync(
        CancellationToken stoppingToken)
    {
        if (!options.Value.Enabled)
            return;

        using var timer = new PeriodicTimer(
            TimeSpan.FromSeconds(5));

        do
        {
            try
            {
                await RecoverAsync(stoppingToken);
            }
            catch (OperationCanceledException)
                when (stoppingToken.IsCancellationRequested)
            {
                return;
            }
            catch (Exception exception)
            {
                logger.LogError(
                    exception,
                    "Battle recovery cycle failed.");
            }
        }
        while (await timer.WaitForNextTickAsync(
            stoppingToken));
    }

    public async Task RecoverAsync(
        CancellationToken cancellationToken)
    {
        await using var scanScope =
            scopes.CreateAsyncScope();

        var scanStore = scanScope.ServiceProvider
            .GetRequiredService<IBattleSessionStore>();

        var ids = await scanStore.GetRecoverableAsync(
            cancellationToken);

        foreach (var id in ids)
        {
            cancellationToken.ThrowIfCancellationRequested();

            try
            {
                await using var scope =
                    scopes.CreateAsyncScope();

                var services = scope.ServiceProvider;

                var store = services
                    .GetRequiredService<IBattleSessionStore>();

                var completion = services
                    .GetRequiredService<BattleCompletionService>();

                var finalizer = services
                    .GetRequiredService<IBattleResultFinalizer>();

                var session = await store.GetAsync(
                    id,
                    cancellationToken);

                if (session is null || session.IsFinalized)
                    continue;

                var now = DateTime.UtcNow;

                var changed = false;

                var reservationMissing = false;
                var reservationConflict = false;
                var reservationAlreadyFinalized = false;

                if (session.Status is
                    BattleMatchStatus.Waiting or
                    BattleMatchStatus.Active)
                {
                    if (now >= session.CreatedAtUtc.AddSeconds(30))
                    {
                        var context = services
                            .GetRequiredService<ApplicationDbContext>();

                        var reservation = await context.BattleMatches
                            .AsNoTracking()
                            .SingleOrDefaultAsync(
                                x => x.Id == session.Id,
                                cancellationToken);

                        if (reservation is null)
                        {
                            reservationMissing = true;
                        }
                        else if (
                            reservation.PlayerAId != session.PlayerA.UserId ||
                            reservation.PlayerBId != session.PlayerB.UserId ||
                            reservation.Type != session.Type ||
                            reservation.DurationSeconds != session.DurationSeconds ||
                            reservation.RatingDay != session.RatingDay)
                        {
                            reservationConflict = true;
                        }
                        else if (reservation.Status is
                            BattleMatchStatus.Completed or
                            BattleMatchStatus.Cancelled)
                        {
                            reservationAlreadyFinalized = true;
                        }
                        else if (reservation.Status is not
                            (BattleMatchStatus.Waiting or
                             BattleMatchStatus.Active))
                        {
                            reservationConflict = true;
                        }
                    }
                }

                if (reservationConflict || reservationAlreadyFinalized)
                {
                    if (store is not RedisBattleSessionStore redisStore)
                    {
                        logger.LogError(
                            "Battle reconciliation store unavailable. MatchId: {MatchId}",
                            id);

                        continue;
                    }

                    var discarded =
                        await redisStore.TryDiscardStaleSessionAsync(
                            session,
                            cancellationToken);

                    if (discarded)
                    {
                        logger.LogWarning(
                            "Stale Battle Redis session discarded. MatchId: {MatchId}, Conflict: {Conflict}",
                            id,
                            reservationConflict);
                    }

                    continue;
                }

                if (reservationMissing)
                {
                    completion.Cancel(
                        session,
                        BattleCompletionReason.ServerFailure,
                        now);

                    changed = true;
                }
                else if (session.Status == BattleMatchStatus.Waiting &&
                    now >= session.CreatedAtUtc.AddSeconds(60))
                {
                    completion.Cancel(
                        session,
                        BattleCompletionReason.ServerFailure,
                        now);

                    changed = true;
                }
                else if (
                    session.Status == BattleMatchStatus.Active)
                {
                    changed = completion.TryComplete(
                        session, now);
                }

                if (changed)
                {
                    var expectedVersion = session.Version++;

                    var update = await store.TryUpdateAsync(
                        session,
                        expectedVersion,
                        cancellationToken: cancellationToken);

                    if (update.Result !=
                        BattleUpdateResult.Success)
                    {
                        continue;
                    }
                }

                if (session.Status is
                    BattleMatchStatus.Completed or
                    BattleMatchStatus.Cancelled)
                {
                    await finalizer.FinalizeAsync(
                        id,
                        cancellationToken);
                }
            }
            catch (OperationCanceledException)
                when (cancellationToken.IsCancellationRequested)
            {
                throw;
            }
            catch (Exception exception)
            {
                logger.LogError(
                    exception,
                    "Battle recovery failed for {MatchId}.",
                    id);
            }
        }
    }
}