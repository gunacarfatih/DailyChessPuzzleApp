using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Battle;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleInvitationQueryService(
    ApplicationDbContext context,
    BattleInvitationMapper mapper)
{
    public async Task<BattleInvitationDto> GetAsync(
        int userId,
        Guid invitationId,
        CancellationToken cancellationToken = default)
    {
        var invitation = await context.BattleInvitations
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.Id == invitationId &&
                    (x.SenderId == userId ||
                     x.RecipientId == userId),
                cancellationToken);

        if (invitation is null)
        {
            throw new AppException(
                404, "BATTLE_INVITATION_NOT_FOUND");
        }

        if (invitation.Status ==
                BattleInvitationStatus.Pending &&
            invitation.ExpiresAtUtc <= DateTime.UtcNow)
        {
            invitation.Status =
                BattleInvitationStatus.Expired;
        }

        return mapper.Map(invitation);
    }
}