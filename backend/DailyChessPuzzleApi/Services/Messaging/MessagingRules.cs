using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Models.Social;

namespace DailyChessPuzzleApi.Services.Messaging;

public static class MessagingRules
{
    public static MessagingAccessResult ResolveAccess(
        SocialAudience audience,
        bool areFriends,
        bool isBlocked,
        bool hasAcceptedConversation)
    {
        if (isBlocked)
            return MessagingAccessResult.Denied;

        if (!Enum.IsDefined(audience))
            return MessagingAccessResult.Denied;

        if (audience == SocialAudience.Nobody)
            return MessagingAccessResult.Denied;

        if (audience == SocialAudience.FriendsOnly &&
            !areFriends)
        {
            return MessagingAccessResult.Denied;
        }

        if (areFriends || hasAcceptedConversation)
            return MessagingAccessResult.Direct;

        return audience == SocialAudience.Everyone
            ? MessagingAccessResult.RequestRequired
            : MessagingAccessResult.Denied;
    }

    public static bool CanAccessConversation(
        Conversation conversation,
        int userId)
    {
        return userId > 0 &&
            (conversation.UserAId == userId ||
             conversation.UserBId == userId);
    }

    public static int? GetOtherUserId(
        Conversation conversation,
        int userId)
    {
        if (userId <= 0)
            return null;

        if (conversation.UserAId == userId)
            return conversation.UserBId;

        if (conversation.UserBId == userId)
            return conversation.UserAId;

        return null;
    }

    public static bool CanEdit(
        Message message,
        int userId,
        DateTime nowUtc,
        int windowMinutes)
    {
        return message.SenderId == userId
            && message.Type == MessageType.Text
            && message.DeletedForEveryoneAtUtc is null
            && nowUtc >= message.CreatedAtUtc
            && nowUtc < message.CreatedAtUtc
                .AddMinutes(windowMinutes);
    }

    public static bool CanDeleteForEveryone(
        Message message,
        int userId,
        DateTime nowUtc,
        int windowMinutes)
    {
        return CanEdit(
            message,
            userId,
            nowUtc,
            windowMinutes);
    }
}