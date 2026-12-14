using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Hubs;
using DailyChessPuzzleApi.Models.Social;
using DailyChessPuzzleApi.Settings;
using Microsoft.AspNetCore.SignalR;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class SocialNotificationPublisher(
    IHubContext<SocialHub> hub,
    IOptions<SocialSettings> options,
    ILogger<SocialNotificationPublisher> logger)
    : ISocialNotificationPublisher
{
    public async Task PublishAsync(
        int userId,
        SocialNotificationType type,
        CancellationToken cancellationToken = default)
    {
        if (!options.Value.Enabled || userId <= 0)
            return;

        try
        {
            await hub.Clients
                .Group(SocialHubGroups.User(userId))
                .SendAsync(
                    "SocialChanged",
                    new SocialNotificationDto(
                        type,
                        DateTime.UtcNow),
                    cancellationToken);
        }
        catch (OperationCanceledException)
            when (cancellationToken.IsCancellationRequested)
        {
            // Database operation has already committed.
        }
        catch (Exception exception)
        {
            logger.LogWarning(
                exception,
                "Social notification delivery failed. Type: {Type}",
                type);
        }
    }

    public Task PublishPairAsync(
        int firstUserId,
        int secondUserId,
        SocialNotificationType type,
        CancellationToken cancellationToken = default)
    {
        if (firstUserId == secondUserId)
        {
            return PublishAsync(
                firstUserId,
                type,
                cancellationToken);
        }

        return Task.WhenAll(
            PublishAsync(
                firstUserId,
                type,
                cancellationToken),

            PublishAsync(
                secondUserId,
                type,
                cancellationToken));
    }
}