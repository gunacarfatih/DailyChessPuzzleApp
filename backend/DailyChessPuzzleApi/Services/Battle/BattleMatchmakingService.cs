using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleMatchmakingService(
    ApplicationDbContext context,
    IBattleQueueStore queue,
    BattleMatchmakingRules rules,
    BattleSessionFactory factory,
    SocialTransactionLocks locks,
    SocialRelationshipQueries relationships,
    BattleMatchReservationService reservations,
    BattleProfileService profiles,
    IBattleSessionStore sessions)
{
    public async Task<BattleSession?> TryMatchAsync(
        int durationSeconds,
        CancellationToken cancellationToken = default)
    {
        var candidates = await queue.GetCandidatesAsync(
            durationSeconds,
            100,
            cancellationToken);

        for (var i = 0; i < candidates.Count; i++)
        {
            var first = candidates[i];

            for (var j = i + 1; j < candidates.Count; j++)
            {
                cancellationToken.ThrowIfCancellationRequested();

                var second = candidates[j];
                var now = DateTime.UtcNow;

                if (!rules.CanMatch(
                    first.Rating,
                    NonNegative(now - first.EnqueuedAtUtc),
                    second.Rating,
                    NonNegative(now - second.EnqueuedAtUtc)))
                {
                    continue;
                }

                var eligible = await context.Users
                    .AsNoTracking()
                    .CountAsync(
                        u => u.EmailVerified &&
                            (u.Id == first.UserId ||
                             u.Id == second.UserId),
                        cancellationToken);

                if (eligible != 2)
                    continue;

                await using var transaction =
                    await context.Database.BeginTransactionAsync(
                        cancellationToken);

                await locks.LockUsersAsync(
                    first.UserId,
                    second.UserId,
                    cancellationToken);

                if (await relationships.IsBlockedAsync(
                    first.UserId,
                    second.UserId,
                    cancellationToken))
                {
                    continue;
                }

                if (await sessions.GetActiveAsync(
                        first.UserId, cancellationToken) is not null ||
                    await sessions.GetActiveAsync(
                        second.UserId, cancellationToken) is not null)
                {
                    continue;
                }

                var firstRating = await profiles.GetRatingAsync(
                    first.UserId,
                    cancellationToken);

                var secondRating = await profiles.GetRatingAsync(
                    second.UserId,
                    cancellationToken);

                if (firstRating != first.Rating)
                {
                    await queue.CancelAsync(
                        first.UserId,
                        first.TicketId,
                        cancellationToken);

                    break;
                }

                if (secondRating != second.Rating)
                {
                    await queue.CancelAsync(
                        second.UserId,
                        second.TicketId,
                        cancellationToken);

                    continue;
                }

                var session = await factory.CreateAsync(
                    first.UserId,
                    firstRating,
                    second.UserId,
                    secondRating,
                    durationSeconds,
                    BattleMatchType.Ranked,
                    cancellationToken: cancellationToken);

                if (session is null)
                    return null;

                await reservations.ReserveAsync(
                    session,
                    cancellationToken);

                var result = await queue.TryMatchAsync(
                    first,
                    second,
                    session,
                    cancellationToken);

                if (result != BattleQueueStatus.Matched)
                {
                    await transaction.RollbackAsync(
                        cancellationToken);

                    var reservation = context.BattleMatches.Local
                        .FirstOrDefault(x => x.Id == session.Id);

                    if (reservation is not null)
                    {
                        context.Entry(reservation).State =
                            EntityState.Detached;
                    }

                    continue;
                }

                await transaction.CommitAsync(
                    cancellationToken);

                return session;
            }
        }

        return null;
    }

    private static TimeSpan NonNegative(TimeSpan value)
        => value < TimeSpan.Zero
            ? TimeSpan.Zero
            : value;
}