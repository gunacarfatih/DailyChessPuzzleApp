using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Exceptions;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed partial class MessageService
{
    public async Task<MessageHistoryResponse> GetHistoryAsync(
        int userId,
        Guid conversationId,
        long? beforeSequence = null,
        int pageSize = 50,
        CancellationToken cancellationToken = default)
    {
        if (pageSize < 1 ||
            pageSize > options.Value.MaximumHistoryPageSize)
        {
            throw new AppException(
                400, "INVALID_MESSAGE_PAGE_SIZE");
        }

        if (beforeSequence.HasValue &&
            beforeSequence.Value <= 0)
        {
            throw new AppException(
                400, "INVALID_MESSAGE_CURSOR");
        }

        await conversations.GetOwnedAsync(
            conversationId,
            userId,
            cancellationToken);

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

        var query = context.Messages
            .AsNoTracking()
            .Where(x =>
                x.ConversationId == conversationId &&
                x.Sequence > member.HiddenThroughSequence &&
                !context.MessageDeletions.Any(
                    deletion =>
                        deletion.MessageId == x.Id &&
                        deletion.UserId == userId));

        if (beforeSequence.HasValue)
        {
            query = query.Where(
                x => x.Sequence < beforeSequence.Value);
        }

        var messages = await query
            .OrderByDescending(x => x.Sequence)
            .Take(pageSize + 1)
            .ToListAsync(cancellationToken);

        var hasMore = messages.Count > pageSize;

        var page = messages
            .Take(pageSize)
            .ToArray();

        return new MessageHistoryResponse(
            conversationId,
            page.Select(
                x => MessageMapper.Map(x, userId))
                .ToArray(),
            hasMore,
            hasMore && page.Length > 0
                ? page[^1].Sequence
                : null);
    }
}