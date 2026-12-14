using DailyChessPuzzleApi.Models.Social;

namespace DailyChessPuzzleApi.Services.Social;

public interface ISocialNotificationPublisher
{
    Task PublishAsync(
        int userId,
        SocialNotificationType type,
        CancellationToken cancellationToken = default);

    Task PublishPairAsync(
        int firstUserId,
        int secondUserId,
        SocialNotificationType type,
        CancellationToken cancellationToken = default);
}