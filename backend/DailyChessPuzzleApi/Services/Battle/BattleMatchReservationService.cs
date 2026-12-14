using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Battle;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleMatchReservationService(
    ApplicationDbContext context,
    BattleRatingQuotaService quota)
{
    // Caller holds both user row locks.
    public async Task ReserveAsync(
        BattleSession session,
        CancellationToken cancellationToken = default)
    {
        if (context.Database.CurrentTransaction is null)
        {
            throw new InvalidOperationException(
                "Battle reservation requires a transaction.");
        }

        if (session.Type == BattleMatchType.RankedFriendly)
        {
            var day = session.RatingDay
                ?? throw new InvalidOperationException(
                    "Battle rating day is missing.");

            await quota.EnsureAvailableAsync(
                session.PlayerA.UserId,
                session.PlayerB.UserId,
                day,
                cancellationToken: cancellationToken);
        }

        context.BattleMatches.Add(new BattleMatch
        {
            Id = session.Id,
            Type = session.Type,
            Status = BattleMatchStatus.Waiting,
            DurationSeconds = session.DurationSeconds,
            PlayerAId = session.PlayerA.UserId,
            PlayerBId = session.PlayerB.UserId,
            RatingDay = session.RatingDay,
            IsRatingApplied = false,
            CreatedAtUtc = session.CreatedAtUtc,
            RematchOfId = session.RematchOfId,
            Version = 0
        });

        await context.SaveChangesAsync(
            cancellationToken);
    }
}