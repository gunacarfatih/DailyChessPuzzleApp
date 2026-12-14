using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Services.Social;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class MessageRequestService(
    ApplicationDbContext context,
    SocialTransactionLocks locks,
    SocialRelationshipQueries relationships,
    ConversationQueries conversations,
    MessageRequestQueries requests,
    MessagingAccessPolicy accessPolicy)
    : IMessageRequestService
{
    public Task<MessageRequestResponse> AcceptAsync(
        int userId,
        Guid requestId,
        CancellationToken cancellationToken = default)
        => RespondAsync(
            userId,
            requestId,
            MessageRequestStatus.Accepted,
            cancellationToken);

    public Task<MessageRequestResponse> RejectAsync(
        int userId,
        Guid requestId,
        CancellationToken cancellationToken = default)
        => RespondAsync(
            userId,
            requestId,
            MessageRequestStatus.Rejected,
            cancellationToken);

    public Task<MessageRequestResponse> CancelAsync(
        int userId,
        Guid requestId,
        CancellationToken cancellationToken = default)
        => RespondAsync(
            userId,
            requestId,
            MessageRequestStatus.Cancelled,
            cancellationToken);

    private async Task<MessageRequestResponse> RespondAsync(
        int userId,
        Guid requestId,
        MessageRequestStatus targetStatus,
        CancellationToken cancellationToken)
    {
        var snapshot = await requests.GetAsync(
            requestId,
            cancellationToken);

        if (snapshot is null ||
            !MessageRequestRules.CanRespond(
                snapshot, userId, targetStatus))
        {
            throw new AppException(
                404, "MESSAGE_REQUEST_NOT_FOUND");
        }

        if (!snapshot.SenderId.HasValue ||
            !snapshot.RecipientId.HasValue)
        {
            throw new AppException(
                409, "MESSAGE_REQUEST_UNAVAILABLE");
        }

        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        await locks.LockUsersAsync(
            snapshot.SenderId.Value,
            snapshot.RecipientId.Value,
            cancellationToken);

        var conversation = await conversations.LockOwnedAsync(
            snapshot.ConversationId,
            userId,
            cancellationToken);

        var request = await requests.LockAsync(
            requestId,
            cancellationToken);

        if (request is null ||
            !MessageRequestRules.CanRespond(
                request, userId, targetStatus))
        {
            throw new AppException(
                404, "MESSAGE_REQUEST_NOT_FOUND");
        }

        if (request.Status == targetStatus)
        {
            await transaction.CommitAsync(cancellationToken);
            return Map(request);
        }

        if (request.Status != MessageRequestStatus.Pending ||
            conversation.Status != ConversationStatus.Pending)
        {
            throw new AppException(
                409, "MESSAGE_REQUEST_NOT_PENDING");
        }

        if (targetStatus == MessageRequestStatus.Accepted)
        {
            var blocked = await relationships.IsBlockedAsync(
                snapshot.SenderId.Value,
                snapshot.RecipientId.Value,
                cancellationToken);

            if (blocked)
            {
                throw new AppException(
                    403, "MESSAGING_NOT_ALLOWED");
            }

            var access = await accessPolicy.GetAccessAsync(
                snapshot.SenderId.Value,
                snapshot.RecipientId.Value,
                false,
                cancellationToken);

            if (access == MessagingAccessResult.Denied)
            {
                throw new AppException(
                    403, "MESSAGING_NOT_ALLOWED");
            }
        }

        var now = DateTime.UtcNow;

        request.Status = targetStatus;
        request.RespondedAtUtc = now;

        conversation.Status =
            targetStatus == MessageRequestStatus.Accepted
                ? ConversationStatus.Active
                : ConversationStatus.Rejected;

        conversation.UpdatedAtUtc = now;

        await context.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);

        return Map(request);
    }

    private static MessageRequestResponse Map(
        MessageRequest request)
        => new(
            request.Id,
            request.ConversationId,
            request.Status,
            request.CreatedAtUtc,
            request.RespondedAtUtc);
}