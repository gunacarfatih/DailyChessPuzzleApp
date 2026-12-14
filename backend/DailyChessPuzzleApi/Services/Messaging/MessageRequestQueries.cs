using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class MessageRequestQueries(
    ApplicationDbContext context)
{
    public Task<MessageRequest?> GetPendingAsync(
        Guid conversationId,
        CancellationToken cancellationToken = default)
    {
        return context.MessageRequests
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.ConversationId == conversationId &&
                     x.Status == MessageRequestStatus.Pending,
                cancellationToken);
    }

    public Task<MessageRequest?> GetLatestAsync(
        Guid conversationId,
        CancellationToken cancellationToken = default)
    {
        return context.MessageRequests
            .AsNoTracking()
            .Where(x => x.ConversationId == conversationId)
            .OrderByDescending(x => x.CreatedAtUtc)
            .ThenByDescending(x => x.Id)
            .FirstOrDefaultAsync(cancellationToken);
    }

    public Task<MessageRequest?> GetAsync(
        Guid requestId,
        CancellationToken cancellationToken = default)
    {
        return context.MessageRequests
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.Id == requestId,
                cancellationToken);
    }

    public async Task<MessageRequest?> LockAsync(
        Guid requestId,
        CancellationToken cancellationToken = default)
    {
        if (context.Database.CurrentTransaction is null)
        {
            throw new InvalidOperationException(
                "An active transaction is required.");
        }

        var rows = await context.MessageRequests
            .FromSqlInterpolated($"""
                SELECT *
                FROM "MessageRequests"
                WHERE "Id" = {requestId}
                FOR UPDATE
                """)
            .ToListAsync(cancellationToken);

        var request = rows.SingleOrDefault();

        if (request is not null)
        {
            await context.Entry(request)
                .ReloadAsync(cancellationToken);
        }

        return request;
    }
}