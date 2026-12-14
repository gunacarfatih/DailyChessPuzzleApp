using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Services.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class ConversationListService(
    ApplicationDbContext context,
    SocialUserMapper userMapper)
{
    public async Task<SocialPage<ConversationListItem>> GetAsync(
        int userId,
        int page = 1,
        int pageSize = 20,
        CancellationToken cancellationToken = default)
    {
        SocialPagination.Validate(page, pageSize);

        var now = DateTime.UtcNow;

        var query =
            from member in context.ConversationMembers.AsNoTracking()
            join conversation in context.Conversations.AsNoTracking()
                on member.ConversationId equals conversation.Id
            where member.UserId == userId &&
                  (conversation.UserAId == userId ||
                   conversation.UserBId == userId) &&
                  conversation.LastMessageSequence >
                      member.HiddenThroughSequence &&
                  context.Messages.Any(message =>
                      message.ConversationId == conversation.Id &&
                      message.Sequence > member.HiddenThroughSequence &&
                      !context.MessageDeletions.Any(deletion =>
                          deletion.MessageId == message.Id &&
                          deletion.UserId == userId))
            orderby conversation.UpdatedAtUtc descending,
                    conversation.Id descending
            select new
            {
                Conversation = conversation,
                Member = member,
                OtherUserId = conversation.UserAId == userId
                    ? conversation.UserBId
                    : conversation.UserAId,
                LastMessage = context.Messages
                    .Where(message =>
                        message.ConversationId == conversation.Id &&
                        message.Sequence > member.HiddenThroughSequence &&
                        !context.MessageDeletions.Any(deletion =>
                            deletion.MessageId == message.Id &&
                            deletion.UserId == userId))
                    .OrderByDescending(message => message.Sequence)
                    .FirstOrDefault(),
                UnreadCount = context.Messages.LongCount(message =>
                    message.ConversationId == conversation.Id &&
                    message.Sequence > member.HiddenThroughSequence &&
                    message.Sequence > member.LastReadSequence &&
                    message.SenderId != userId &&
                    message.DeletedForEveryoneAtUtc == null &&
                    !context.MessageDeletions.Any(deletion =>
                        deletion.MessageId == message.Id &&
                        deletion.UserId == userId))
            };


        var rows = await query
            .Skip((page - 1) * pageSize)
            .Take(pageSize + 1)
            .ToListAsync(cancellationToken);

        var otherIds = rows
            .Where(x => x.OtherUserId.HasValue)
            .Select(x => x.OtherUserId!.Value)
            .Distinct()
            .ToArray();

        var users = await context.Users
            .AsNoTracking()
            .Where(x =>
                otherIds.Contains(x.Id) &&
                x.EmailVerified)
            .Select(x => new
            {
                x.Id,
                x.Username,
                x.CountryCode
            })
            .ToDictionaryAsync(
                x => x.Id,
                cancellationToken);

        var items = new List<ConversationListItem>();

        foreach (var row in rows)
        {
            SocialUserDto? otherUser = null;

            if (row.OtherUserId.HasValue &&
                users.TryGetValue(
                    row.OtherUserId.Value,
                    out var user))
            {
                otherUser = userMapper.Map(
                    user.Id,
                    user.Username,
                    user.CountryCode);
            }

            var muted = row.Member.IsMuted &&
                (!row.Member.MutedUntilUtc.HasValue ||
                 row.Member.MutedUntilUtc.Value > now);

            items.Add(new ConversationListItem(
                row.Conversation.Id,
                otherUser,
                row.Conversation.Status,
                row.LastMessage is null
                    ? null
                    : MessageMapper.Map(
                        row.LastMessage, userId),
                row.UnreadCount,
                muted,
                muted ? row.Member.MutedUntilUtc : null,
                row.Conversation.UpdatedAtUtc));
        }

        return SocialPagination.Create(
            items,
            page,
            pageSize);
    }
}