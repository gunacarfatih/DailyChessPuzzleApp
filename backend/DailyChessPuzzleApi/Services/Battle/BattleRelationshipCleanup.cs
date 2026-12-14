using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Battle;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Battle;

public static class BattleRelationshipCleanup
{
    public static Task<int> CancelPendingInvitationsAsync(
        ApplicationDbContext context,
        int firstUserId,
        int secondUserId,
        DateTime nowUtc,
        CancellationToken cancellationToken = default)
    {
        if (context.Database.CurrentTransaction is null)
        {
            throw new InvalidOperationException(
                "Relationship cleanup requires a transaction.");
        }

        return context.BattleInvitations
            .Where(x =>
                x.Status == BattleInvitationStatus.Pending &&
                (
                    (x.SenderId == firstUserId &&
                     x.RecipientId == secondUserId) ||
                    (x.SenderId == secondUserId &&
                     x.RecipientId == firstUserId)
                ))
            .ExecuteUpdateAsync(
                setters => setters
                    .SetProperty(
                        x => x.Status,
                        BattleInvitationStatus.Cancelled)
                    .SetProperty(
                        x => x.RespondedAtUtc,
                        (DateTime?)nowUtc)
                    .SetProperty(
                        x => x.Version,
                        x => x.Version + 1),
                cancellationToken);
    }
}