using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Models.Social;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class SocialCommandService(
    IFriendRequestService requests,
    IFriendshipService friendships,
    SocialPrivacyService privacy,
    ISocialNotificationPublisher notifications)
{
    public async Task<FriendRequestResponse> SendAsync(
        int senderId,
        int recipientId,
        CancellationToken cancellationToken = default)
    {
        var result = await requests.SendAsync(
            senderId,
            recipientId,
            cancellationToken);

        await notifications.PublishPairAsync(
            senderId,
            recipientId,
            SocialNotificationType.FriendRequestsChanged,
            cancellationToken);

        return result;
    }

    public async Task RemoveAsync(
        int userId,
        int targetUserId,
        CancellationToken cancellationToken = default)
    {
        await friendships.RemoveAsync(
            userId,
            targetUserId,
            cancellationToken);

        await notifications.PublishPairAsync(
            userId,
            targetUserId,
            SocialNotificationType.FriendsChanged,
            cancellationToken);
    }

    public async Task BlockAsync(
        int userId,
        int targetUserId,
        CancellationToken cancellationToken = default)
    {
        await friendships.BlockAsync(
            userId,
            targetUserId,
            cancellationToken);

        await notifications.PublishPairAsync(
            userId,
            targetUserId,
            SocialNotificationType.FriendsChanged,
            cancellationToken);

        await notifications.PublishPairAsync(
            userId,
            targetUserId,
            SocialNotificationType.FriendRequestsChanged,
            cancellationToken);

        await notifications.PublishAsync(
            userId,
            SocialNotificationType.BlockListChanged,
            cancellationToken);
    }

    public async Task UnblockAsync(
        int userId,
        int targetUserId,
        CancellationToken cancellationToken = default)
    {
        await friendships.UnblockAsync(
            userId,
            targetUserId,
            cancellationToken);

        await notifications.PublishAsync(
            userId,
            SocialNotificationType.BlockListChanged,
            cancellationToken);
    }

    public async Task<SocialPrivacyDto> UpdatePrivacyAsync(
        int userId,
        SocialPrivacyDto request,
        CancellationToken cancellationToken = default)
    {
        var result = await privacy.UpdateAsync(
            userId,
            request,
            cancellationToken);

        await notifications.PublishAsync(
            userId,
            SocialNotificationType.PrivacyChanged,
            cancellationToken);

        return result;
    }
}