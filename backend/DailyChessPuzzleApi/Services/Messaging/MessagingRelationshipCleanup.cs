using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Messaging;

public static class MessagingRelationshipCleanup
{
    public static async Task OnBlockedAsync(
        ApplicationDbContext context,
        int firstUserId,
        int secondUserId,
        DateTime nowUtc,
        CancellationToken cancellationToken = default)
    {
        EnsureTransaction(context);

        var first = Math.Min(firstUserId, secondUserId);
        var second = Math.Max(firstUserId, secondUserId);

        var conversations = context.Conversations
            .Where(x =>
                x.UserAId == first &&
                x.UserBId == second);

        await conversations
            .Where(x => x.Status == ConversationStatus.Pending)
            .ExecuteUpdateAsync(
                setters => setters
                    .SetProperty(
                        x => x.Status,
                        ConversationStatus.Rejected)
                    .SetProperty(
                        x => x.UpdatedAtUtc,
                        nowUtc),
                cancellationToken);

        await context.MessageRequests
            .Where(x =>
                conversations.Any(c =>
                    c.Id == x.ConversationId) &&
                x.Status == MessageRequestStatus.Pending)
            .ExecuteUpdateAsync(
                setters => setters
                    .SetProperty(
                        x => x.Status,
                        MessageRequestStatus.Cancelled)
                    .SetProperty(
                        x => x.RespondedAtUtc,
                        (DateTime?)nowUtc),
                cancellationToken);
    }

    public static async Task OnAccountDeletedAsync(
        ApplicationDbContext context,
        int userId,
        DateTime nowUtc,
        CancellationToken cancellationToken = default)
    {
        EnsureTransaction(context);

        await context.Conversations
            .Where(x =>
                x.UserAId == userId ||
                x.UserBId == userId)
            .ExecuteUpdateAsync(
                setters => setters
                    .SetProperty(
                        x => x.Status,
                        ConversationStatus.Closed)
                    .SetProperty(
                        x => x.UpdatedAtUtc,
                        nowUtc),
                cancellationToken);

        await context.MessageRequests
            .Where(x =>
                (x.SenderId == userId ||
                 x.RecipientId == userId) &&
                x.Status == MessageRequestStatus.Pending)
            .ExecuteUpdateAsync(
                setters => setters
                    .SetProperty(
                        x => x.Status,
                        MessageRequestStatus.Cancelled)
                    .SetProperty(
                        x => x.RespondedAtUtc,
                        (DateTime?)nowUtc),
                cancellationToken);

        await context.MessageReports
            .Where(x =>
                x.ReporterId == userId ||
                x.ReportedUserId == userId)
            .ExecuteUpdateAsync(
                setters => setters
                    .SetProperty(
                        x => x.Description,
                        (string?)null),
                cancellationToken);

        // Nullable user references are anonymized
        // by PostgreSQL ON DELETE SET NULL.
        // Personal membership and deletion records
        // are removed by ON DELETE CASCADE.
    }

    private static void EnsureTransaction(
        ApplicationDbContext context)
    {
        if (context.Database.CurrentTransaction is null)
        {
            throw new InvalidOperationException(
                "An active transaction is required.");
        }
    }
}