using DailyChessPuzzleApi.Models.Social;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class SocialRules
{
    public static (int UserAId, int UserBId) NormalizePair(
        int firstUserId,
        int secondUserId)
    {
        if (firstUserId <= 0 ||
            secondUserId <= 0 ||
            firstUserId == secondUserId)
        {
            throw new ArgumentException("Invalid user pair.");
        }

        return (
            Math.Min(firstUserId, secondUserId),
            Math.Max(firstUserId, secondUserId));
    }

    public static bool IsAudienceAllowed(
        SocialAudience audience,
        bool areFriends,
        bool isBlocked)
    {
        if (isBlocked)
            return false;

        return audience switch
        {
            SocialAudience.Everyone => true,
            SocialAudience.FriendsOnly => areFriends,
            SocialAudience.Nobody => false,
            _ => false
        };
    }

    public static bool IsPending(
        FriendRequest request,
        DateTime nowUtc)
    {
        return request.Status == FriendRequestStatus.Pending
            && request.ExpiresAtUtc > nowUtc;
    }

    public static bool CanRetryRejectedRequest(
        FriendRequest request,
        DateTime nowUtc,
        int cooldownDays)
    {
        if (request.Status != FriendRequestStatus.Rejected)
            return true;

        return request.RespondedAtUtc.HasValue
            && request.RespondedAtUtc.Value
                .AddDays(cooldownDays) <= nowUtc;
    }

    public static bool CanSendBattleInvite(
        SocialAudience audience,
        bool areFriends,
        bool isBlocked)
    {
        return areFriends
            && !isBlocked
            && audience == SocialAudience.FriendsOnly;
    }

    public static bool IsValidPrivacy(
        SocialPrivacySettings settings)
    {
        return
            (settings.FriendRequests is
                SocialAudience.Everyone or SocialAudience.Nobody)
            && Enum.IsDefined(settings.Messages)
            && (settings.BattleInvites is
                SocialAudience.FriendsOnly or SocialAudience.Nobody)
            && Enum.IsDefined(settings.OnlineStatus)
            && Enum.IsDefined(settings.LastSeen);
    }
}