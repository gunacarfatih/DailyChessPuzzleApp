using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class SocialAccessPolicy(
    ApplicationDbContext context,
    SocialRelationshipQueries relationships)
{
    public Task<bool> CanSendMessageRequestAsync(
        int senderId,
        int recipientId,
        CancellationToken cancellationToken = default)
    {
        return IsAllowedAsync(
            senderId,
            recipientId,
            privacy => privacy.Messages,
            false,
            cancellationToken);
    }

    public Task<bool> CanSendBattleInviteAsync(
        int senderId,
        int recipientId,
        CancellationToken cancellationToken = default)
    {
        return IsAllowedAsync(
            senderId,
            recipientId,
            privacy => privacy.BattleInvites,
            true,
            cancellationToken);
    }

    public Task<bool> CanViewOnlineStatusAsync(
        int viewerId,
        int targetUserId,
        CancellationToken cancellationToken = default)
    {
        return IsAllowedAsync(
            viewerId,
            targetUserId,
            privacy => privacy.OnlineStatus,
            false,
            cancellationToken);
    }

    public Task<bool> CanViewLastSeenAsync(
        int viewerId,
        int targetUserId,
        CancellationToken cancellationToken = default)
    {
        return IsAllowedAsync(
            viewerId,
            targetUserId,
            privacy => privacy.LastSeen,
            false,
            cancellationToken);
    }

    private async Task<bool> IsAllowedAsync(
        int actorId,
        int targetId,
        Func<SocialPrivacySettings, SocialAudience>
            selectAudience,
        bool requireFriendship,
        CancellationToken cancellationToken)
    {
        if (actorId <= 0 ||
            targetId <= 0 ||
            actorId == targetId)
        {
            return false;
        }

        var validUsers = await context.Users.CountAsync(
            x => (x.Id == actorId || x.Id == targetId)
                 && x.EmailVerified,
            cancellationToken);

        if (validUsers != 2)
            return false;

        if (await relationships.IsBlockedAsync(
                actorId, targetId, cancellationToken))
        {
            return false;
        }

        var areFriends = await relationships.AreFriendsAsync(
            actorId, targetId, cancellationToken);

        if (requireFriendship && !areFriends)
            return false;

        var privacy = await relationships.GetPrivacyAsync(
            targetId, cancellationToken);

        return SocialRules.IsAudienceAllowed(
            selectAudience(privacy),
            areFriends,
            false);
    }
}