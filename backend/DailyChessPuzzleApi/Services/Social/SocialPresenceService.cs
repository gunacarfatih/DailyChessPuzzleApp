using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Models.Social;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class SocialPresenceService(
    ISocialPresenceStore store,
    SocialAccessPolicy accessPolicy,
    ILogger<SocialPresenceService> logger)
{
    public async Task<SocialPresenceDto> GetAsync(
        int viewerId,
        int targetUserId,
        CancellationToken cancellationToken = default)
    {
        var isSelf = viewerId == targetUserId;

        var canViewStatus = isSelf ||
            await accessPolicy.CanViewOnlineStatusAsync(
                viewerId,
                targetUserId,
                cancellationToken);

        // Last-seen timestamps must not expose hidden
        // online activity.
        if (!canViewStatus)
        {
            return new SocialPresenceDto(
                SocialPresenceStatus.Hidden,
                null);
        }

        var canViewLastSeen = isSelf ||
            await accessPolicy.CanViewLastSeenAsync(
                viewerId,
                targetUserId,
                cancellationToken);

        try
        {
            var snapshot = await store.GetAsync(
                targetUserId);

            return new SocialPresenceDto(
                snapshot.Status,
                canViewLastSeen &&
                snapshot.Status == SocialPresenceStatus.Offline
                    ? snapshot.LastSeenAtUtc
                    : null);
        }
        catch (RedisException exception)
        {
            logger.LogWarning(
                exception,
                "Social presence is temporarily unavailable.");

            return new SocialPresenceDto(
                SocialPresenceStatus.Hidden,
                null);
        }
    }
}