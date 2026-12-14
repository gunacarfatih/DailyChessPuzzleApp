using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed partial class MessageMutationService
{
    public async Task<MessageDeletionResponse>
        DeleteForEveryoneAsync(
            int userId,
            Guid conversationId,
            Guid messageId,
            DeleteMessageRequest request,
            CancellationToken cancellationToken = default)
    {
        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        await conversations.LockOwnedAsync(
            conversationId,
            userId,
            cancellationToken);

        var message = await messages.LockAsync(
            conversationId,
            messageId,
            cancellationToken);

        EnsureSender(message, userId);

        if (message.DeletedForEveryoneAtUtc.HasValue)
        {
            await transaction.CommitAsync(
                cancellationToken);

            return new MessageDeletionResponse(
                message.Id,
                true,
                true,
                message.DeletedForEveryoneAtUtc.Value);
        }

        var now = DateTime.UtcNow;

        if (!MessagingRules.CanDeleteForEveryone(
                message,
                userId,
                now,
                options.Value.DeleteForEveryoneWindowMinutes))
        {
            throw new AppException(
                409, "MESSAGE_DELETE_NOT_ALLOWED");
        }

        EnsureVersion(message, request.Version);

        message.Content = null;
        message.SystemPayloadJson = null;
        message.DeletedForEveryoneAtUtc = now;
        message.Version = checked(message.Version + 1);

        await context.SaveChangesAsync(
            cancellationToken);

        await transaction.CommitAsync(
            cancellationToken);

        return new MessageDeletionResponse(
            message.Id,
            true,
            true,
            now);
    }

    public async Task<MessageDeletionResponse>
        DeleteForSelfAsync(
            int userId,
            Guid conversationId,
            Guid messageId,
            CancellationToken cancellationToken = default)
    {
        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        await conversations.LockOwnedAsync(
            conversationId,
            userId,
            cancellationToken);

        await messages.LockAsync(
            conversationId,
            messageId,
            cancellationToken);

        var member = await messages.LockMemberAsync(
            conversationId,
            userId,
            cancellationToken);

        var existing = await context.MessageDeletions
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.MessageId == messageId &&
                     x.UserId == userId,
                cancellationToken);

        if (existing is not null)
        {
            await transaction.CommitAsync(
                cancellationToken);

            return new MessageDeletionResponse(
                messageId,
                true,
                false,
                existing.DeletedAtUtc);
        }

        var now = DateTime.UtcNow;

        context.MessageDeletions.Add(
            new MessageDeletion
            {
                MessageId = messageId,
                UserId = userId,
                DeletedAtUtc = now
            });

        member.UpdatedAtUtc = now;

        await context.SaveChangesAsync(
            cancellationToken);

        await transaction.CommitAsync(
            cancellationToken);

        return new MessageDeletionResponse(
            messageId,
            true,
            false,
            now);
    }
}