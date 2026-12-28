using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Battle;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleInvitationExpirationService(
    ApplicationDbContext context)
{
    public Task<DateTime?> GetNextExpirationAsync(
        CancellationToken cancellationToken = default)
    {
        return context.BattleInvitations
            .AsNoTracking()
            .Where(x =>
                x.Status == BattleInvitationStatus.Pending)
            .OrderBy(x => x.ExpiresAtUtc)
            .Select(x => (DateTime?)x.ExpiresAtUtc)
            .FirstOrDefaultAsync(cancellationToken);
    }

    public Task<int> ExpireAsync(
        DateTime nowUtc,
        int? senderId = null,
        CancellationToken cancellationToken = default)
    {
        return context.BattleInvitations
            .Where(x =>
                x.Status == BattleInvitationStatus.Pending &&
                x.ExpiresAtUtc <= nowUtc &&
                (!senderId.HasValue ||
                    x.SenderId == senderId.Value))
            .ExecuteUpdateAsync(
                setters => setters
                    .SetProperty(
                        x => x.Status,
                        BattleInvitationStatus.Expired)
                    .SetProperty(
                        x => x.RespondedAtUtc,
                        nowUtc)
                    .SetProperty(
                        x => x.Version,
                        x => x.Version + 1),
                cancellationToken);
    }
}
