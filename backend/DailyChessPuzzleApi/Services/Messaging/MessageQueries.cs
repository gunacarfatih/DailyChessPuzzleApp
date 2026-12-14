using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class MessageQueries(
    ApplicationDbContext context)
{
    public async Task<Message> LockAsync(
        Guid conversationId,
        Guid messageId,
        CancellationToken cancellationToken = default)
    {
        if (context.Database.CurrentTransaction is null)
        {
            throw new InvalidOperationException(
                "An active transaction is required.");
        }

        var rows = await context.Messages
            .FromSqlInterpolated($"""
                SELECT *
                FROM "Messages"
                WHERE "Id" = {messageId}
                  AND "ConversationId" = {conversationId}
                FOR UPDATE
                """)
            .ToListAsync(cancellationToken);

        var message = rows.SingleOrDefault();

        if (message is null)
        {
            throw new AppException(
                404, "MESSAGE_NOT_FOUND");
        }

        await context.Entry(message)
            .ReloadAsync(cancellationToken);

        return message;
    }

    public async Task<ConversationMember> LockMemberAsync(
        Guid conversationId,
        int userId,
        CancellationToken cancellationToken = default)
    {
        if (context.Database.CurrentTransaction is null)
        {
            throw new InvalidOperationException(
                "An active transaction is required.");
        }

        var rows = await context.ConversationMembers
            .FromSqlInterpolated($"""
                SELECT *
                FROM "ConversationMembers"
                WHERE "ConversationId" = {conversationId}
                  AND "UserId" = {userId}
                FOR UPDATE
                """)
            .ToListAsync(cancellationToken);

        var member = rows.SingleOrDefault();

        if (member is null)
        {
            throw new AppException(
                404, "CONVERSATION_NOT_FOUND");
        }

        await context.Entry(member)
            .ReloadAsync(cancellationToken);

        return member;
    }
}