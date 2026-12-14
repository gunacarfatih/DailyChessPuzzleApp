using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Services.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleInvitationAccessPolicy(
    ApplicationDbContext context,
    SocialAccessPolicy social,
    IBattleSessionStore sessions,
    IBattleQueueStore queue)
{
    public async Task EnsureAllowedAsync(
        int senderId,
        int recipientId,
        Guid? conversationId,
        CancellationToken cancellationToken = default)
    {
        if (senderId == recipientId)
        {
            throw new AppException(
                400, "BATTLE_SELF_INVITATION");
        }

        if (!await social.CanSendBattleInviteAsync(
            senderId,
            recipientId,
            cancellationToken))
        {
            throw new AppException(
                403, "BATTLE_INVITATION_NOT_ALLOWED");
        }

        if (await sessions.GetActiveAsync(
                senderId, cancellationToken) is not null ||
            await sessions.GetActiveAsync(
                recipientId, cancellationToken) is not null)
        {
            throw new AppException(
                409, "BATTLE_PLAYER_BUSY");
        }

        if (await queue.GetAsync(
                senderId, cancellationToken) is not null ||
            await queue.GetAsync(
                recipientId, cancellationToken) is not null)
        {
            throw new AppException(
                409, "BATTLE_PLAYER_QUEUED");
        }

        if (conversationId.HasValue)
        {
            var valid = await context.Conversations
                .AsNoTracking()
                .AnyAsync(x =>
                    x.Id == conversationId.Value &&
                    x.Status == ConversationStatus.Active &&
                    (
                        (x.UserAId == senderId &&
                         x.UserBId == recipientId) ||
                        (x.UserAId == recipientId &&
                         x.UserBId == senderId)
                    ),
                    cancellationToken);

            if (!valid)
            {
                throw new AppException(
                    404, "BATTLE_CONVERSATION_NOT_FOUND");
            }
        }
    }
}