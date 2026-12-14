using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class MessageSyncService(
    ApplicationDbContext context,
    ConversationQueries conversations,
    IOptions<MessagingSettings> options)
{
    public async Task<MessageSyncResponse> GetAsync(
        int userId,
        Guid conversationId,
        long afterSequence = 0,
        int pageSize = 50,
        CancellationToken cancellationToken = default)
    {
        if (pageSize < 1 ||
            pageSize > options.Value.MaximumHistoryPageSize)
        {
            throw new AppException(
                400, "INVALID_MESSAGE_PAGE_SIZE");
        }

        var conversation = await conversations.GetOwnedAsync(
            conversationId,
            userId,
            cancellationToken);

        if (!MessageReceiptRules.IsValidSequence(
                afterSequence,
                conversation.LastMessageSequence))
        {
            throw new AppException(
                400, "INVALID_MESSAGE_CURSOR");
        }

        var member = await context.ConversationMembers
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.ConversationId == conversationId &&
                     x.UserId == userId,
                cancellationToken);

        if (member is null)
        {
            throw new AppException(
                404, "CONVERSATION_NOT_FOUND");
        }

        var cursor = Math.Max(
            afterSequence,
            member.HiddenThroughSequence);

        var upperBound =
            conversation.LastMessageSequence;

        var rows = await context.Messages
            .AsNoTracking()
            .Where(x =>
                x.ConversationId == conversationId &&
                x.Sequence > cursor &&
                x.Sequence <= upperBound &&
                !context.MessageDeletions.Any(
                    deletion =>
                        deletion.MessageId == x.Id &&
                        deletion.UserId == userId))
            .OrderBy(x => x.Sequence)
            .Take(pageSize + 1)
            .ToListAsync(cancellationToken);

        var hasMore = rows.Count > pageSize;

        var page = rows.Take(pageSize).ToArray();

        var nextCursor = hasMore
            ? page[^1].Sequence
            : upperBound;

        return new MessageSyncResponse(
            conversationId,
            page.Select(
                x => MessageMapper.Map(x, userId))
                .ToArray(),
            nextCursor,
            upperBound,
            hasMore);
    }
}