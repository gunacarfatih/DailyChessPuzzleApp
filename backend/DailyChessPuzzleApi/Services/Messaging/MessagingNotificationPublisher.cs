using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Hubs;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Settings;
using Microsoft.AspNetCore.SignalR;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class MessagingNotificationPublisher(
    IHubContext<SocialHub> hub,
    IOptions<MessagingSettings> options,
    ILogger<MessagingNotificationPublisher> logger)
    : IMessagingNotificationPublisher
{
    public async Task PublishAsync(
        int userId,
        Guid conversationId,
        MessagingEventType type,
        CancellationToken cancellationToken = default)
    {
        if (!options.Value.Enabled || userId <= 0)
            return;

        try
        {
            await hub.Clients
                .Group($"social:user:{userId}")
                .SendAsync(
                    "MessagingChanged",
                    new MessagingEventDto(
                        type,
                        conversationId,
                        DateTime.UtcNow),
                    cancellationToken);
        }
        catch (Exception exception)
        {
            logger.LogWarning(
                exception,
                "Messaging notification could not be published. Type: {Type}",
                type);
        }
    }

    public Task PublishPairAsync(
        int firstUserId,
        int secondUserId,
        Guid conversationId,
        MessagingEventType type,
        CancellationToken cancellationToken = default)
    {
        if (firstUserId == secondUserId)
        {
            return PublishAsync(
                firstUserId,
                conversationId,
                type,
                cancellationToken);
        }

        return Task.WhenAll(
            PublishAsync(
                firstUserId,
                conversationId,
                type,
                cancellationToken),
            PublishAsync(
                secondUserId,
                conversationId,
                type,
                cancellationToken));
    }
}