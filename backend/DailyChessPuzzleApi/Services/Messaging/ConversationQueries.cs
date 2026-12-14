using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Services.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class ConversationQueries(
    ApplicationDbContext context)
{
    public Task<Conversation?> FindPairAsync(
        int firstUserId,
        int secondUserId,
        CancellationToken cancellationToken = default)
    {
        var (first, second) = SocialRules.NormalizePair(
            firstUserId,
            secondUserId);

        return context.Conversations
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.UserAId == first &&
                     x.UserBId == second,
                cancellationToken);
    }

    public async Task<Conversation> GetOwnedAsync(
        Guid conversationId,
        int userId,
        CancellationToken cancellationToken = default)
    {
        var conversation = await context.Conversations
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.Id == conversationId &&
                     (x.UserAId == userId ||
                      x.UserBId == userId),
                cancellationToken);

        if (conversation is null)
        {
            throw new AppException(
                404, "CONVERSATION_NOT_FOUND");
        }

        return conversation;
    }

    public async Task<Conversation> LockOwnedAsync(
        Guid conversationId,
        int userId,
        CancellationToken cancellationToken = default)
    {
        if (context.Database.CurrentTransaction is null)
        {
            throw new InvalidOperationException(
                "An active transaction is required.");
        }

        var rows = await context.Conversations
            .FromSqlInterpolated($"""
                SELECT *
                FROM "Conversations"
                WHERE "Id" = {conversationId}
                  AND (
                    "UserAId" = {userId}
                    OR "UserBId" = {userId}
                  )
                FOR UPDATE
                """)
            .ToListAsync(cancellationToken);

        var conversation = rows.SingleOrDefault();

        if (conversation is null)
        {
            throw new AppException(
                404, "CONVERSATION_NOT_FOUND");
        }

        await context.Entry(conversation)
            .ReloadAsync(cancellationToken);

        return conversation;
    }
}