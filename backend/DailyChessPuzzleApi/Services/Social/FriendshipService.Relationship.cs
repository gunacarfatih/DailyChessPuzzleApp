using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Social;

public sealed partial class FriendshipService
{
    public async Task<SocialRelationshipResponse>
        GetRelationshipAsync(
            int userId,
            int targetUserId,
            CancellationToken cancellationToken = default)
    {
        ValidateTarget(userId, targetUserId);

        var (first, second) =
            SocialRules.NormalizePair(
                userId, targetUserId);

        var targetExists = await context.Users.AnyAsync(
            x => x.Id == targetUserId &&
                 x.EmailVerified,
            cancellationToken);

        if (!targetExists)
        {
            throw new AppException(
                404, "SOCIAL_USER_NOT_FOUND");
        }

        var blockedByMe =
            await context.UserBlocks.AnyAsync(
                x => x.BlockerId == userId &&
                     x.BlockedUserId == targetUserId,
                cancellationToken);

        if (blockedByMe)
        {
            return Restricted(
                SocialRelationshipStatus.Blocked);
        }

        var blockedByOther =
            await context.UserBlocks.AnyAsync(
                x => x.BlockerId == targetUserId &&
                     x.BlockedUserId == userId,
                cancellationToken);

        if (blockedByOther)
        {
            return Restricted(
                SocialRelationshipStatus.Unavailable);
        }

        var friendship = await context.Friendships
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.UserAId == first &&
                     x.UserBId == second,
                cancellationToken);

        var privacy = await relationships.GetPrivacyAsync(
            targetUserId, cancellationToken);

        if (friendship is not null)
        {
            return new SocialRelationshipResponse(
                SocialRelationshipStatus.Friends,
                null,
                friendship.CreatedAtUtc,
                false,
                SocialRules.IsAudienceAllowed(
                    privacy.Messages, true, false),
                SocialRules.CanSendBattleInvite(
                    privacy.BattleInvites, true, false));
        }

        var now = DateTime.UtcNow;

        var pending = await context.FriendRequests
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.UserAId == first &&
                     x.UserBId == second &&
                     x.Status == FriendRequestStatus.Pending &&
                     x.ExpiresAtUtc > now,
                cancellationToken);

        var status = pending is null
            ? SocialRelationshipStatus.None
            : pending.SenderId == userId
                ? SocialRelationshipStatus.OutgoingRequest
                : SocialRelationshipStatus.IncomingRequest;

        return new SocialRelationshipResponse(
            status,
            pending?.Id,
            null,
            pending is null &&
                privacy.FriendRequests == SocialAudience.Everyone,
            SocialRules.IsAudienceAllowed(
                privacy.Messages, false, false),
            false);
    }

    private static SocialRelationshipResponse Restricted(
        SocialRelationshipStatus status)
    {
        return new SocialRelationshipResponse(
            status,
            null,
            null,
            false,
            false,
            false);
    }
}