using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Social;
using DailyChessPuzzleApi.Services.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleInvitationNotificationService(
    ApplicationDbContext context,
    ISocialNotificationPublisher notifications,
    ILogger<BattleInvitationNotificationService> logger)
{
    public async Task NotifyAsync(
        Guid invitationId,
        CancellationToken cancellationToken = default)
    {
        try
        {
            var pair = await context.BattleInvitations
                .AsNoTracking()
                .Where(x => x.Id == invitationId)
                .Select(x => new
                {
                    x.SenderId,
                    x.RecipientId
                })
                .SingleOrDefaultAsync(cancellationToken);

            if (pair is null ||
                !pair.SenderId.HasValue ||
                !pair.RecipientId.HasValue)
            {
                return;
            }

            await notifications.PublishPairAsync(
                pair.SenderId.Value,
                pair.RecipientId.Value,
                SocialNotificationType.BattleInvitesChanged,
                cancellationToken);
        }
        catch (OperationCanceledException)
            when (cancellationToken.IsCancellationRequested)
        {
            throw;
        }
        catch (Exception exception)
        {
            logger.LogWarning(
                exception,
                "Battle invitation notification failed.");
        }
    }
}