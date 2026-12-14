using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Services.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class ConversationService(
    ApplicationDbContext context,
    SocialTransactionLocks locks,
    ConversationQueries queries,
    MessagingAccessPolicy accessPolicy)
    : IConversationService
{
    public async Task<ConversationResponse> OpenAsync(
        int userId,
        int targetUserId,
        CancellationToken cancellationToken = default)
    {
        if (userId <= 0 ||
            targetUserId <= 0 ||
            userId == targetUserId)
        {
            throw new AppException(
                400, "INVALID_CONVERSATION_TARGET");
        }

        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        await locks.LockUsersAsync(
            userId,
            targetUserId,
            cancellationToken);

        var existing = await queries.FindPairAsync(
            userId,
            targetUserId,
            cancellationToken);

        var access = await accessPolicy.GetAccessAsync(
            userId,
            targetUserId,
            existing?.Status == ConversationStatus.Active,
            cancellationToken);

        if (access == MessagingAccessResult.Denied)
        {
            throw new AppException(
                403, "MESSAGING_NOT_ALLOWED");
        }

        if (existing is not null)
        {
            var conversation = await queries.LockOwnedAsync(
                existing.Id,
                userId,
                cancellationToken);

            if (conversation.Status ==
                ConversationStatus.Closed)
            {
                throw new AppException(
                    409, "CONVERSATION_CLOSED");
            }

            if (access == MessagingAccessResult.Direct &&
                conversation.Status !=
                    ConversationStatus.Active)
            {
                var now = DateTime.UtcNow;

                conversation.Status =
                    ConversationStatus.Active;

                conversation.UpdatedAtUtc = now;

                await context.MessageRequests
                    .Where(x =>
                        x.ConversationId == conversation.Id &&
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

                await context.SaveChangesAsync(
                    cancellationToken);
            }

            await transaction.CommitAsync(
                cancellationToken);

            return ConversationMapper.Map(
                conversation,
                access);
        }

        var (first, second) = SocialRules.NormalizePair(
            userId,
            targetUserId);

        var createdAt = DateTime.UtcNow;

        var created = new Conversation
        {
            Id = Guid.NewGuid(),
            UserAId = first,
            UserBId = second,
            Status = access == MessagingAccessResult.Direct
                ? ConversationStatus.Active
                : ConversationStatus.Pending,
            CreatedAtUtc = createdAt,
            UpdatedAtUtc = createdAt
        };

        context.Conversations.Add(created);

        context.ConversationMembers.AddRange(
            new ConversationMember
            {
                ConversationId = created.Id,
                UserId = first,
                JoinedAtUtc = createdAt,
                UpdatedAtUtc = createdAt
            },
            new ConversationMember
            {
                ConversationId = created.Id,
                UserId = second,
                JoinedAtUtc = createdAt,
                UpdatedAtUtc = createdAt
            });

        await context.SaveChangesAsync(
            cancellationToken);

        await transaction.CommitAsync(
            cancellationToken);

        return ConversationMapper.Map(
            created,
            access);
    }

    public async Task<ConversationResponse> GetAsync(
        int userId,
        Guid conversationId,
        CancellationToken cancellationToken = default)
    {
        var conversation = await queries.GetOwnedAsync(
            conversationId,
            userId,
            cancellationToken);

        var otherUserId = MessagingRules.GetOtherUserId(
            conversation,
            userId);

        var access = MessagingAccessResult.Denied;

        if (otherUserId.HasValue &&
            conversation.Status != ConversationStatus.Closed)
        {
            access = await accessPolicy.GetAccessAsync(
                userId,
                otherUserId.Value,
                conversation.Status == ConversationStatus.Active,
                cancellationToken);
        }

        return ConversationMapper.Map(
            conversation,
            access);
    }
}