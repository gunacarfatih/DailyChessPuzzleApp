using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Battle;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleReservationReconciliationService(
    ApplicationDbContext context,
    IBattleSessionStore sessions)
{
    public async Task<int> ReconcileAsync(
        CancellationToken cancellationToken = default)
    {
        var now = DateTime.UtcNow;

        // Conservative grace period:
        // maximum match duration plus recovery allowance.
        var cutoff = now.AddMinutes(-10);

        var candidates = await context.BattleMatches
            .AsNoTracking()
            .Where(x =>
                (x.Status == BattleMatchStatus.Waiting ||
                 x.Status == BattleMatchStatus.Active) &&
                x.CreatedAtUtc <= cutoff)
            .OrderBy(x => x.CreatedAtUtc)
            .Take(100)
            .Select(x => x.Id)
            .ToListAsync(cancellationToken);

        var cancelled = 0;

        foreach (var matchId in candidates)
        {
            cancellationToken.ThrowIfCancellationRequested();

            await using var transaction =
                await context.Database.BeginTransactionAsync(
                    cancellationToken);

            // Same advisory lock as the result finalizer.
            var lockKey = BitConverter.ToInt64(
                matchId.ToByteArray(), 0);

            await context.Database.ExecuteSqlInterpolatedAsync(
                $"SELECT pg_advisory_xact_lock({lockKey})",
                cancellationToken);

            var match = await context.BattleMatches
                .AsNoTracking()
                .SingleOrDefaultAsync(
                    x => x.Id == matchId,
                    cancellationToken);

            if (match is null ||
                match.Status is not
                    (BattleMatchStatus.Waiting or
                     BattleMatchStatus.Active))
            {
                continue;
            }

            // Redis exceptions must propagate.
            // A connection failure is not a missing session.
            var session = await sessions.GetAsync(
                matchId,
                cancellationToken);

            if (session is not null)
                continue;

            var hasResults = await context.BattlePlayerResults
                .AsNoTracking()
                .AnyAsync(
                    x => x.MatchId == matchId,
                    cancellationToken);

            if (hasResults)
                continue;

            var completedAt = DateTime.UtcNow;

            var updated = await context.BattleMatches
                .Where(x =>
                    x.Id == matchId &&
                    x.Version == match.Version &&
                    (x.Status == BattleMatchStatus.Waiting ||
                     x.Status == BattleMatchStatus.Active))
                .ExecuteUpdateAsync(
                    setters => setters
                        .SetProperty(
                            x => x.Status,
                            BattleMatchStatus.Cancelled)
                        .SetProperty(
                            x => x.CompletionReason,
                            (BattleCompletionReason?)
                                BattleCompletionReason.ServerFailure)
                        .SetProperty(
                            x => x.CompletedAtUtc,
                            (DateTime?)completedAt)
                        .SetProperty(
                            x => x.WinnerUserId,
                            (int?)null)
                        .SetProperty(
                            x => x.IsRatingApplied,
                            false)
                        .SetProperty(
                            x => x.Version,
                            x => x.Version + 1),
                    cancellationToken);

            await transaction.CommitAsync(
                cancellationToken);

            cancelled += updated;
        }

        return cancelled;
    }
}