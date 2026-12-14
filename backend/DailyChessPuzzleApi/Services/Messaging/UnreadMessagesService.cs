using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class UnreadMessagesService(
    ApplicationDbContext context)
{
    public async Task<UnreadMessagesResponse> GetAsync(
        int userId,
        CancellationToken cancellationToken = default)
    {
        var unread =
            from member in context.ConversationMembers
                .AsNoTracking()
            join conversation in context.Conversations
                .AsNoTracking()
                on member.ConversationId equals conversation.Id
            join message in context.Messages
                .AsNoTracking()
                on member.ConversationId equals message.ConversationId
            where member.UserId == userId &&
                  (conversation.UserAId == userId ||
                   conversation.UserBId == userId) &&
                  conversation.Status == ConversationStatus.Active &&
                  message.SenderId != userId &&
                  message.Sequence > member.LastReadSequence &&
                  message.Sequence > member.HiddenThroughSequence &&
                  message.DeletedForEveryoneAtUtc == null &&
                  !context.MessageDeletions.Any(
                      deletion =>
                          deletion.MessageId == message.Id &&
                          deletion.UserId == userId)
            select new
            {
                message.Id,
                message.ConversationId
            };

        var counts = await unread
            .GroupBy(x => x.ConversationId)
            .Select(group => group.LongCount())
            .ToListAsync(cancellationToken);

        var pendingRequests = await context.MessageRequests
            .AsNoTracking()
            .CountAsync(
                x => x.RecipientId == userId &&
                     x.Status == MessageRequestStatus.Pending,
                cancellationToken);

        return new UnreadMessagesResponse(
            counts.Sum(),
            counts.Count,
            pendingRequests);
    }
}