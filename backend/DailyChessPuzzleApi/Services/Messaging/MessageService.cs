using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Services.Social;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed partial class MessageService(
    ApplicationDbContext context,
    SocialTransactionLocks locks,
    ConversationQueries conversations,
    MessagingAccessPolicy accessPolicy,
    MessageRequestWriter requestWriter,
    MessageRequestQueries requestQueries,
    MessageContentValidator contentValidator,
    IOptions<MessagingSettings> options)
    : IMessageService
{
    public async Task<SendMessageResponse> SendAsync(
        int userId,
        Guid conversationId,
        SendMessageRequest request,
        CancellationToken cancellationToken = default)
    {
        if (request.ClientMessageId == Guid.Empty)
        {
            throw new AppException(
                400, "INVALID_CLIENT_MESSAGE_ID");
        }

        var content = contentValidator.Validate(
            request.Content);

        var fingerprint = MessageFingerprint.Create(content);

        var snapshot = await conversations.GetOwnedAsync(
            conversationId,
            userId,
            cancellationToken);

        var recipientId = MessagingRules.GetOtherUserId(
            snapshot,
            userId);

        if (!recipientId.HasValue)
        {
            throw new AppException(
                409, "CONVERSATION_CLOSED");
        }

        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        await locks.LockUsersAsync(
            userId,
            recipientId.Value,
            cancellationToken);

        var conversation =
            await conversations.LockOwnedAsync(
                conversationId,
                userId,
                cancellationToken);

        var existing = await context.Messages
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.ConversationId == conversationId &&
                     x.SenderId == userId &&
                     x.ClientMessageId ==
                         request.ClientMessageId,
                cancellationToken);

        if (existing is not null)
        {
            if (existing.Type != MessageType.Text ||
                existing.OriginalContentFingerprint != fingerprint)
            {
                throw new AppException(
                    409, "MESSAGE_OPERATION_CONFLICT");
            }

            var pending = await requestQueries.GetPendingAsync(
                conversationId,
                cancellationToken);

            await transaction.CommitAsync(
                cancellationToken);

            return new SendMessageResponse(
                MessageMapper.Map(existing, userId),
                conversation.Status,
                pending?.Id);
        }

        if (conversation.Status ==
            ConversationStatus.Closed)
        {
            throw new AppException(
                409, "CONVERSATION_CLOSED");
        }

        var access = await accessPolicy.GetAccessAsync(
            userId,
            recipientId.Value,
            conversation.Status == ConversationStatus.Active,
            cancellationToken);

        if (access == MessagingAccessResult.Denied)
        {
            throw new AppException(
                403, "MESSAGING_NOT_ALLOWED");
        }

        var now = DateTime.UtcNow;

        var recentMessageCount = await context.Messages
            .AsNoTracking()
            .CountAsync(
                x => x.SenderId == userId &&
                     x.CreatedAtUtc > now.AddMinutes(-1),
                cancellationToken);

        if (recentMessageCount >=
            options.Value.MaximumMessagesPerMinute)
        {
            throw new AppException(
                429, "MESSAGE_RATE_LIMIT_EXCEEDED");
        }

        Guid? requestId = null;

        if (access == MessagingAccessResult.RequestRequired)
        {
            var messageRequest =
                await requestWriter.CreateForFirstMessageAsync(
                    conversation,
                    userId,
                    recipientId.Value,
                    now,
                    cancellationToken);

            requestId = messageRequest.Id;
        }
        else if (conversation.Status !=
                 ConversationStatus.Active)
        {
            conversation.Status =
                ConversationStatus.Active;

            await context.MessageRequests
                .Where(x =>
                    x.ConversationId == conversationId &&
                    x.Status == MessageRequestStatus.Pending)
                .ExecuteUpdateAsync(
                    setters => setters
                        .SetProperty(
                            x => x.Status,
                            MessageRequestStatus.Accepted)
                        .SetProperty(
                            x => x.RespondedAtUtc,
                            (DateTime?)now),
                    cancellationToken);
        }

        var sequence = checked(
            conversation.LastMessageSequence + 1);

        var message = new Message
        {
            Id = Guid.NewGuid(),
            ConversationId = conversationId,
            SenderId = userId,
            ClientMessageId = request.ClientMessageId,
            OriginalContentFingerprint = fingerprint,
            Sequence = sequence,
            Type = MessageType.Text,
            Content = content,
            CreatedAtUtc = now,
            Version = 0
        };

        conversation.LastMessageSequence = sequence;
        conversation.LastMessageAtUtc = now;
        conversation.UpdatedAtUtc = now;

        context.Messages.Add(message);

        await context.SaveChangesAsync(
            cancellationToken);

        await transaction.CommitAsync(
            cancellationToken);

        return new SendMessageResponse(
            MessageMapper.Map(message, userId),
            conversation.Status,
            requestId);
    }
}