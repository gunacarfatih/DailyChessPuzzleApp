using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Services.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class MessagingAccessPolicy(
    ApplicationDbContext context,
    SocialRelationshipQueries relationships)
{
    public async Task<MessagingAccessResult> GetAccessAsync(
        int senderId,
        int recipientId,
        bool hasAcceptedConversation,
        CancellationToken cancellationToken = default)
    {
        if (senderId <= 0 ||
            recipientId <= 0 ||
            senderId == recipientId)
        {
            return MessagingAccessResult.Denied;
        }

        var validUsers = await context.Users
            .AsNoTracking()
            .CountAsync(
                x => (x.Id == senderId ||
                      x.Id == recipientId) &&
                     x.EmailVerified,
                cancellationToken);

        if (validUsers != 2)
            return MessagingAccessResult.Denied;

        var blocked = await relationships.IsBlockedAsync(
            senderId,
            recipientId,
            cancellationToken);

        if (blocked)
            return MessagingAccessResult.Denied;

        var friends = await relationships.AreFriendsAsync(
            senderId,
            recipientId,
            cancellationToken);

        var privacy = await relationships.GetPrivacyAsync(
            recipientId,
            cancellationToken);

        return MessagingRules.ResolveAccess(
            privacy.Messages,
            friends,
            blocked,
            hasAcceptedConversation);
    }
}