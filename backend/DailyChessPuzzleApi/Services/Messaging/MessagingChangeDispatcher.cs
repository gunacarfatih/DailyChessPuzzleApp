using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class MessagingChangeDispatcher(
    ApplicationDbContext context,
    IMessagingNotificationPublisher notifications,
    ILogger<MessagingChangeDispatcher> logger,
    DailyChessPuzzleApi.Services.Social.SocialRelationshipQueries relationships)
{
    public async Task NotifyConversationAsync(
        Guid conversationId,
        MessagingEventType type,
        CancellationToken cancellationToken = default)
    {
        try
        {
            var participants = await context.Conversations
                .AsNoTracking()
                .Where(x => x.Id == conversationId)
                .Select(x => new
                {
                    x.UserAId,
                    x.UserBId
                })
                .SingleOrDefaultAsync(cancellationToken);

            if (participants is null)
                return;

            if (participants.UserAId.HasValue &&
                participants.UserBId.HasValue)
            {
                if (type == MessagingEventType.ReceiptChanged &&
                    await relationships.IsBlockedAsync(
                        participants.UserAId.Value,
                        participants.UserBId.Value,
                        cancellationToken))
                {
                    return;
                }

                await notifications.PublishPairAsync(
                    participants.UserAId.Value,
                    participants.UserBId.Value,
                    conversationId,
                    type,
                    cancellationToken);

                return;
            }

            var remainingUserId =
                participants.UserAId ??
                participants.UserBId;

            if (remainingUserId.HasValue)
            {
                await notifications.PublishAsync(
                    remainingUserId.Value,
                    conversationId,
                    type,
                    cancellationToken);
            }
        }
        catch (Exception exception)
        {
            logger.LogWarning(
                exception,
                "Messaging change notification failed.");
        }
    }

    public Task NotifyUserAsync(
        int userId,
        Guid conversationId,
        MessagingEventType type,
        CancellationToken cancellationToken = default)
    {
        return notifications.PublishAsync(
            userId,
            conversationId,
            type,
            cancellationToken);
    }
}