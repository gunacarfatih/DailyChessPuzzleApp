using DailyChessPuzzleApi.Models.Messaging;

namespace DailyChessPuzzleApi.Services.Messaging;

public interface IMessagingNotificationPublisher
{
    Task PublishAsync(
        int userId,
        Guid conversationId,
        MessagingEventType type,
        CancellationToken cancellationToken = default);

    Task PublishPairAsync(
        int firstUserId,
        int secondUserId,
        Guid conversationId,
        MessagingEventType type,
        CancellationToken cancellationToken = default);
}