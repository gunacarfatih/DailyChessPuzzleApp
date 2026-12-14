using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Models.Battle;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleInvitationListService(
    ApplicationDbContext context,
    BattleInvitationMapper mapper)
{
    public async Task<IReadOnlyList<BattleInvitationDto>>
        GetPendingAsync(
            int userId,
            bool incoming,
            CancellationToken cancellationToken = default)
    {
        var now = DateTime.UtcNow;

        var invitations = await context.BattleInvitations
            .AsNoTracking()
            .Where(x =>
                x.Status == BattleInvitationStatus.Pending &&
                x.ExpiresAtUtc > now &&
                (incoming
                    ? x.RecipientId == userId
                    : x.SenderId == userId))
            .OrderByDescending(x => x.CreatedAtUtc)
            .Take(100)
            .ToListAsync(cancellationToken);

        return invitations
            .Select(mapper.Map)
            .ToArray();
    }
}