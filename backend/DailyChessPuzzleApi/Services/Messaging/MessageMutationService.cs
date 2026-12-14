using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Services.Social;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed partial class MessageMutationService(
    ApplicationDbContext context,
    ConversationQueries conversations,
    MessageQueries messages,
    MessageContentValidator contentValidator,
    SocialTransactionLocks locks,
    MessagingAccessPolicy accessPolicy,
    IOptions<MessagingSettings> options)
    : IMessageMutationService
{
    public async Task<MessageResponse> EditAsync(
        int userId,
        Guid conversationId,
        Guid messageId,
        EditMessageRequest request,
        CancellationToken cancellationToken = default)
    {
        var content = contentValidator.Validate(
            request.Content);

        var snapshot = await conversations.GetOwnedAsync(
            conversationId,
            userId,
            cancellationToken);

        var otherUserId = MessagingRules.GetOtherUserId(
            snapshot, userId);

        if (!otherUserId.HasValue)
        {
            throw new AppException(
                409, "CONVERSATION_CLOSED");
        }

        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        await locks.LockUsersAsync(
            userId,
            otherUserId.Value,
            cancellationToken);

        var conversation = await conversations.LockOwnedAsync(
            conversationId,
            userId,
            cancellationToken);

        var access = await accessPolicy.GetAccessAsync(
            userId,
            otherUserId.Value,
            conversation.Status == ConversationStatus.Active,
            cancellationToken);

        if (access == MessagingAccessResult.Denied ||
            conversation.Status == ConversationStatus.Closed ||
            conversation.Status == ConversationStatus.Rejected)
        {
            throw new AppException(
                403, "MESSAGING_NOT_ALLOWED");
        }

        var message = await messages.LockAsync(
            conversationId,
            messageId,
            cancellationToken);

        EnsureSender(message, userId);

        var member = await messages.LockMemberAsync(
            conversationId,
            userId,
            cancellationToken);

        var personallyDeleted = await context.MessageDeletions
            .AsNoTracking()
            .AnyAsync(
                x => x.MessageId == messageId &&
                     x.UserId == userId,
                cancellationToken);

        if (message.Sequence <= member.HiddenThroughSequence ||
            personallyDeleted)
        {
            throw new AppException(
                404, "MESSAGE_NOT_VISIBLE");
        }

        var now = DateTime.UtcNow;

        if (!MessagingRules.CanEdit(
                message,
                userId,
                now,
                options.Value.EditWindowMinutes))
        {
            throw new AppException(
                409, "MESSAGE_EDIT_NOT_ALLOWED");
        }

        EnsureVersion(message, request.Version);

        if (message.Content != content)
        {
            message.Content = content;
            message.EditedAtUtc = now;
            message.Version = checked(message.Version + 1);

            await context.SaveChangesAsync(
                cancellationToken);
        }

        await transaction.CommitAsync(
            cancellationToken);

        return MessageMapper.Map(message, userId);
    }

    private static void EnsureSender(
        Message message,
        int userId)
    {
        if (message.SenderId != userId)
        {
            throw new AppException(
                403, "MESSAGE_MUTATION_FORBIDDEN");
        }
    }

    private static void EnsureVersion(
        Message message,
        long expectedVersion)
    {
        if (message.Version != expectedVersion)
        {
            throw new AppException(
                409, "MESSAGE_VERSION_CONFLICT");
        }
    }
}