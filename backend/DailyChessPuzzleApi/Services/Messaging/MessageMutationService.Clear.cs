using DailyChessPuzzleApi.DTOs.Messaging;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed partial class MessageMutationService
{
    public async Task<ClearConversationResponse>
        ClearConversationAsync(
            int userId,
            Guid conversationId,
            CancellationToken cancellationToken = default)
    {
        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        var conversation = await conversations.LockOwnedAsync(
            conversationId,
            userId,
            cancellationToken);

        var member = await messages.LockMemberAsync(
            conversationId,
            userId,
            cancellationToken);

        var now = DateTime.UtcNow;

        member.HiddenThroughSequence = Math.Max(
            member.HiddenThroughSequence,
            conversation.LastMessageSequence);

        member.UpdatedAtUtc = now;

        await context.SaveChangesAsync(
            cancellationToken);

        await transaction.CommitAsync(
            cancellationToken);

        return new ClearConversationResponse(
            conversationId,
            member.HiddenThroughSequence,
            now);
    }
}