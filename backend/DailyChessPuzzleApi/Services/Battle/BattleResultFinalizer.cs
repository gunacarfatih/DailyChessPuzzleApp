using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class BattleResultFinalizer(
    ApplicationDbContext context,
    IBattleSessionStore store,
    BattleResultFactory results,
    BattleProfileUpdater updater,
    BattleSystemMessageWriter systemMessages,
    BattleRatingQuotaService quota,
    IOptions<BattleSettings> options)
    : IBattleResultFinalizer
{
    public async Task<bool> FinalizeAsync(
        Guid matchId,
        CancellationToken cancellationToken = default)
    {
        var session = await store.GetAsync(
            matchId,
            cancellationToken);

        if (session is null)
            return false;

        if (session.IsFinalized)
            return true;

        if (session.Status is not
            (BattleMatchStatus.Completed or
             BattleMatchStatus.Cancelled))
        {
            return false;
        }

        if (session.CompletedAtUtc is null ||
            session.CompletionReason is null)
        {
            throw new InvalidOperationException(
                "Incomplete Battle terminal state.");
        }

        await PersistAsync(
            session,
            cancellationToken);

        var durableMatch = await context.BattleMatches
            .AsNoTracking()
            .SingleAsync(
                x => x.Id == matchId,
                cancellationToken);

        if (durableMatch.Status is not
            (BattleMatchStatus.Completed or
             BattleMatchStatus.Cancelled))
        {
            throw new InvalidOperationException(
                "Battle durable result is not terminal.");
        }

        for (var attempt = 0; attempt < 8; attempt++)
        {
            var latest = await store.GetAsync(
                matchId,
                cancellationToken);

            if (latest is null || latest.IsFinalized)
                return true;

            var expectedVersion = latest.Version++;

            var statusChanged = latest.Status != durableMatch.Status;

            latest.Status = durableMatch.Status;
            latest.WinnerUserId = durableMatch.WinnerUserId;
            latest.CompletionReason = durableMatch.CompletionReason;

            if (statusChanged)
            {
                latest.CompletedAtUtc = durableMatch.CompletedAtUtc;
            }

            latest.IsFinalized = true;

            var update = await store.TryUpdateAsync(
                latest,
                expectedVersion,
                cancellationToken: cancellationToken);

            if (update.Result == BattleUpdateResult.Success)
                return true;

            if (update.Result !=
                BattleUpdateResult.VersionConflict)
            {
                return false;
            }
        }

        return false;
    }

    private async Task PersistAsync(
        BattleSession session,
        CancellationToken cancellationToken)
    {
        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        // Serialize finalization of the same match,
        // including retries from different workers.
        var lockKey = BitConverter.ToInt64(
            session.Id.ToByteArray(), 0);

        await context.Database.ExecuteSqlInterpolatedAsync(
            $"SELECT pg_advisory_xact_lock({lockKey})",
            cancellationToken);

        var existingResults =
            await context.BattlePlayerResults
                .AsNoTracking()
                .CountAsync(
                    x => x.MatchId == session.Id,
                    cancellationToken);

        if (existingResults == 2)
        {
            await transaction.CommitAsync(
                cancellationToken);

            return;
        }

        if (existingResults != 0)
        {
            throw new InvalidOperationException(
                "Partial Battle result detected.");
        }

        var firstId = session.PlayerA.UserId;
        var secondId = session.PlayerB.UserId;

        // Same lock order as the social subsystem.
        var users = await context.Users
            .FromSqlInterpolated($"""
                SELECT *
                FROM "Users"
                WHERE "Id" IN ({firstId}, {secondId})
                ORDER BY "Id"
                FOR UPDATE
                """)
            .AsNoTracking()
            .ToListAsync(cancellationToken);

        var existingIds = users
            .Select(x => x.Id)
            .ToHashSet();

        var now = session.CompletedAtUtc!.Value;

        var durableReservation = await context.BattleMatches
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.Id == session.Id,
                cancellationToken);

        var reservationValid =
            durableReservation is not null &&
            durableReservation.Type == session.Type &&
            durableReservation.DurationSeconds ==
                session.DurationSeconds &&
            durableReservation.PlayerAId == firstId &&
            durableReservation.PlayerBId == secondId &&
            durableReservation.RatingDay == session.RatingDay &&
            durableReservation.Status is
                (BattleMatchStatus.Waiting or
                 BattleMatchStatus.Active);

        if (!reservationValid ||
            existingIds.Count != 2)
        {
            session.Status = BattleMatchStatus.Cancelled;
            session.WinnerUserId = null;
            session.CompletionReason =
                BattleCompletionReason.ServerFailure;
        }

        if (session.Status == BattleMatchStatus.Completed &&
            session.Type == BattleMatchType.RankedFriendly)
        {
            var ratingDay = session.RatingDay
                ?? throw new InvalidOperationException(
                    "Ranked friendly rating day is missing.");

            var reservation = await context.BattleMatches
                .AsNoTracking()
                .SingleOrDefaultAsync(
                    x => x.Id == session.Id,
                    cancellationToken);

            if (reservation is null ||
                reservation.Type != session.Type ||
                reservation.RatingDay != ratingDay ||
                reservation.PlayerAId != firstId ||
                reservation.PlayerBId != secondId)
            {
                throw new InvalidOperationException(
                    "Invalid ranked friendly reservation.");
            }

            var ratingQuota = await quota.GetAsync(
                firstId,
                secondId,
                ratingDay,
                session.Id,
                cancellationToken);

            if (ratingQuota.CompletedMatches >=
                ratingQuota.DailyLimit)
            {
                session.Status = BattleMatchStatus.Cancelled;
                session.WinnerUserId = null;
                session.CompletionReason =
                    BattleCompletionReason.ServerFailure;
            }
        }

        var updateProfiles =
            session.Status == BattleMatchStatus.Completed;

        var firstProfile = await GetProfileAsync(
            firstId,
            existingIds.Contains(firstId),
            updateProfiles,
            now,
            cancellationToken);

        var secondProfile = await GetProfileAsync(
            secondId,
            existingIds.Contains(secondId),
            updateProfiles,
            now,
            cancellationToken);

        var firstRating =
            firstProfile?.Rating ??
            session.PlayerA.RatingAtStart;

        var secondRating =
            secondProfile?.Rating ??
            session.PlayerB.RatingAtStart;

        var firstResult = results.Create(
            session,
            session.PlayerA,
            session.PlayerB,
            1,
            existingIds.Contains(firstId)
                ? firstId
                : null,
            firstRating,
            secondRating);

        var secondResult = results.Create(
            session,
            session.PlayerB,
            session.PlayerA,
            2,
            existingIds.Contains(secondId)
                ? secondId
                : null,
            secondRating,
            firstRating);

        await UpsertMatchAsync(
            session,
            existingIds,
            cancellationToken);

        context.BattlePlayerResults.AddRange(
            firstResult,
            secondResult);

        if (firstProfile is not null)
        {
            updater.Apply(
                firstProfile,
                firstResult,
                session.Type,
                now);
        }

        if (secondProfile is not null)
        {
            updater.Apply(
                secondProfile,
                secondResult,
                session.Type,
                now);
        }

        await context.SaveChangesAsync(
            cancellationToken);

        if (existingIds.Contains(firstId) &&
            existingIds.Contains(secondId))
        {
            await systemMessages.WriteResultAsync(
                session,
                firstResult,
                secondResult,
                cancellationToken);
        }

        await transaction.CommitAsync(
            cancellationToken);
    }
}