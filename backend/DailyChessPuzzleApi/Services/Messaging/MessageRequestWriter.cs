using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class MessageRequestWriter(
    ApplicationDbContext context,
    MessageRequestQueries queries,
    IOptions<MessagingSettings> options)
{
    public async Task<MessageRequest> CreateForFirstMessageAsync(
        Conversation conversation,
        int senderId,
        int recipientId,
        DateTime nowUtc,
        CancellationToken cancellationToken = default)
    {
        if (context.Database.CurrentTransaction is null)
        {
            throw new InvalidOperationException(
                "An active transaction is required.");
        }

        if (!MessagingRules.CanAccessConversation(
                conversation, senderId) ||
            MessagingRules.GetOtherUserId(
                conversation, senderId) != recipientId)
        {
            throw new AppException(
                404, "CONVERSATION_NOT_FOUND");
        }

        if (conversation.Status == ConversationStatus.Active ||
            conversation.Status == ConversationStatus.Closed)
        {
            throw new AppException(
                409, "INVALID_MESSAGE_REQUEST_STATE");
        }

        var pending = await queries.GetPendingAsync(
            conversation.Id,
            cancellationToken);

        if (pending is not null)
        {
            throw new AppException(
                409,
                pending.SenderId == senderId
                    ? "MESSAGE_REQUEST_ALREADY_PENDING"
                    : "INCOMING_MESSAGE_REQUEST_EXISTS");
        }

        var latest = await queries.GetLatestAsync(
            conversation.Id,
            cancellationToken);

        if (latest is not null &&
            !MessageRequestRules.CanRetry(
                latest,
                nowUtc,
                options.Value.RejectedRequestCooldownDays))
        {
            throw new AppException(
                429, "MESSAGE_REQUEST_COOLDOWN");
        }

        var request = new MessageRequest
        {
            Id = Guid.NewGuid(),
            ConversationId = conversation.Id,
            SenderId = senderId,
            RecipientId = recipientId,
            Status = MessageRequestStatus.Pending,
            CreatedAtUtc = nowUtc
        };

        conversation.Status = ConversationStatus.Pending;
        conversation.UpdatedAtUtc = nowUtc;

        context.MessageRequests.Add(request);

        // The caller saves the request and the first message
        // in the same transaction.

        return request;
    }
}