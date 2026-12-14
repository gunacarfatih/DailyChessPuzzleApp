using DailyChessPuzzleApi.Services.Social;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class MessageReceiptService(
    ApplicationDbContext context,
    ConversationQueries conversations,
    MessageQueries messages,
    SocialRelationshipQueries relationships)
    : IMessageReceiptService
{
    public async Task<ConversationReceiptResponse> GetAsync(
        int userId,
        Guid conversationId,
        CancellationToken cancellationToken = default)
    {
        var conversation = await conversations.GetOwnedAsync(
            conversationId,
            userId,
            cancellationToken);

        var members = await context.ConversationMembers
            .AsNoTracking()
            .Where(x => x.ConversationId == conversationId)
            .ToListAsync(cancellationToken);

        var member = members.SingleOrDefault(
            x => x.UserId == userId);

        if (member is null)
        {
            throw new AppException(
                404, "CONVERSATION_NOT_FOUND");
        }

        var other = members.SingleOrDefault(
            x => x.UserId != userId);

        if (other is not null &&
            await relationships.IsBlockedAsync(
                userId,
                other.UserId,
                cancellationToken))
        {
            other = null;
        }

        return Map(conversation, member, other);
    }

    public Task<ConversationReceiptResponse> MarkDeliveredAsync(
        int userId,
        Guid conversationId,
        long sequence,
        CancellationToken cancellationToken = default)
        => UpdateAsync(
            userId,
            conversationId,
            sequence,
            false,
            cancellationToken);

    public Task<ConversationReceiptResponse> MarkReadAsync(
        int userId,
        Guid conversationId,
        long sequence,
        CancellationToken cancellationToken = default)
        => UpdateAsync(
            userId,
            conversationId,
            sequence,
            true,
            cancellationToken);

    private async Task<ConversationReceiptResponse> UpdateAsync(
        int userId,
        Guid conversationId,
        long sequence,
        bool markRead,
        CancellationToken cancellationToken)
    {
        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        var conversation = await conversations.LockOwnedAsync(
            conversationId,
            userId,
            cancellationToken);

        if (!MessageReceiptRules.IsValidSequence(
                sequence,
                conversation.LastMessageSequence))
        {
            throw new AppException(
                400, "INVALID_MESSAGE_SEQUENCE");
        }

        var member = await messages.LockMemberAsync(
            conversationId,
            userId,
            cancellationToken);

        var delivered = MessageReceiptRules.Advance(
            member.LastDeliveredSequence,
            sequence);

        var read = markRead
            ? MessageReceiptRules.Advance(
                member.LastReadSequence,
                sequence)
            : member.LastReadSequence;

        if (delivered != member.LastDeliveredSequence ||
            read != member.LastReadSequence)
        {
            member.LastDeliveredSequence = delivered;
            member.LastReadSequence = read;
            member.UpdatedAtUtc = DateTime.UtcNow;

            await context.SaveChangesAsync(
                cancellationToken);
        }

        var otherUserId = MessagingRules.GetOtherUserId(
            conversation,
            userId);

        ConversationMember? other = null;

        if (otherUserId.HasValue)
        {
            other = await context.ConversationMembers
                .AsNoTracking()
                .SingleOrDefaultAsync(
                    x => x.ConversationId == conversationId &&
                         x.UserId == otherUserId.Value,
                    cancellationToken);
        }

        await transaction.CommitAsync(
            cancellationToken);

        if (other is not null &&
            await relationships.IsBlockedAsync(
                userId,
                other.UserId,
                cancellationToken))
        {
            other = null;
        }

        return Map(conversation, member, other);
    }

    private static ConversationReceiptResponse Map(
        Conversation conversation,
        ConversationMember member,
        ConversationMember? other)
        => new(
            conversation.Id,
            member.LastDeliveredSequence,
            member.LastReadSequence,
            other?.LastDeliveredSequence ?? 0,
            other?.LastReadSequence ?? 0,
            conversation.LastMessageSequence);
}