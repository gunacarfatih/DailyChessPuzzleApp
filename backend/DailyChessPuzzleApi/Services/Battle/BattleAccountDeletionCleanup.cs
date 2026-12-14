using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Battle;

public static class BattleAccountDeletionCleanup
{
    public static async Task ApplyAsync(
        ApplicationDbContext context,
        int userId,
        DateTime nowUtc,
        CancellationToken cancellationToken = default)
    {
        if (context.Database.CurrentTransaction is null)
        {
            throw new InvalidOperationException(
                "Account deletion requires a transaction.");
        }

        await context.BattleInvitations
            .Where(x =>
                x.Status == BattleInvitationStatus.Pending &&
                (x.SenderId == userId ||
                 x.RecipientId == userId))
            .ExecuteUpdateAsync(
                setters => setters
                    .SetProperty(
                        x => x.Status,
                        BattleInvitationStatus.Cancelled)
                    .SetProperty(
                        x => x.RespondedAtUtc,
                        (DateTime?)nowUtc)
                    .SetProperty(
                        x => x.Version,
                        x => x.Version + 1),
                cancellationToken);

        // Remove identifying Battle payloads from retained chats.
// Keep sequence numbers and message tombstones intact.
        await context.Messages
            .Where(message =>
                (message.Type == MessageType.BattleInvite ||
                 message.Type == MessageType.BattleResult) &&
                message.DeletedForEveryoneAtUtc == null &&
                context.Conversations.Any(conversation =>
                    conversation.Id == message.ConversationId &&
                    (conversation.UserAId == userId ||
                     conversation.UserBId == userId)))
            .ExecuteUpdateAsync(
                setters => setters
                    .SetProperty(
                        x => x.Content,
                        (string?)null)
                    .SetProperty(
                        x => x.SystemPayloadJson,
                        (string?)null)
                    .SetProperty(
                        x => x.DeletedForEveryoneAtUtc,
                        (DateTime?)nowUtc)
                    .SetProperty(
                        x => x.Version,
                        x => x.Version + 1),
                cancellationToken);

        await context.BattleMatches
            .Where(x => x.WinnerUserId == userId)
            .ExecuteUpdateAsync(
                setters => setters
                    .SetProperty(
                        x => x.WinnerUserId,
                        (int?)null)
                    .SetProperty(
                        x => x.Version,
                        x => x.Version + 1),
                cancellationToken);
    }
}