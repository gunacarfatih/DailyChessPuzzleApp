using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Services.Messaging;
using DailyChessPuzzleApi.Services.Social;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[Route("api/messaging/requests")]
[ServiceFilter(typeof(MessagingAvailabilityFilter))]
public sealed class MessageRequestsController(
    ApplicationDbContext context,
    IMessageRequestService requests,
    SocialUserMapper mapper,
    MessagingChangeDispatcher notifications)
    : SocialControllerBase
{
    [HttpGet("incoming")]
    [EnableRateLimiting("messaging-read")]
    public Task<IActionResult> Incoming(
        CancellationToken ct,
        int page = 1,
        int pageSize = 20)
        => ListAsync(true, page, pageSize, ct);

    [HttpGet("outgoing")]
    [EnableRateLimiting("messaging-read")]
    public Task<IActionResult> Outgoing(
        CancellationToken ct,
        int page = 1,
        int pageSize = 20)
        => ListAsync(false, page, pageSize, ct);

    private async Task<IActionResult> ListAsync(
        bool incoming,
        int page,
        int pageSize,
        CancellationToken ct)
    {
        SocialPagination.Validate(page, pageSize);

        var userId = CurrentUserId;

        var query =
            from request in context.MessageRequests.AsNoTracking()
            join user in context.Users.AsNoTracking()
                on (incoming
                    ? request.SenderId
                    : request.RecipientId)
                equals (int?)user.Id
            where request.Status == MessageRequestStatus.Pending
                && user.EmailVerified
                && (incoming
                    ? request.RecipientId == userId
                    : request.SenderId == userId)
                && !context.UserBlocks.Any(block =>
                    (block.BlockerId == userId &&
                     block.BlockedUserId == user.Id) ||
                    (block.BlockerId == user.Id &&
                     block.BlockedUserId == userId))
            orderby request.CreatedAtUtc descending,
                    request.Id descending
            select new
            {
                request.Id,
                request.ConversationId,
                request.Status,
                request.CreatedAtUtc,
                UserId = user.Id,
                user.Username,
                user.CountryCode
            };

        var rows = await query
            .Skip((page - 1) * pageSize)
            .Take(pageSize + 1)
            .ToListAsync(ct);

        var items = rows.Select(row => new
        {
            RequestId = row.Id,
            row.ConversationId,
            row.Status,
            row.CreatedAtUtc,
            User = mapper.Map(
                row.UserId,
                row.Username,
                row.CountryCode)
        }).ToList();

        return Success(
            SocialPagination.Create(
                items, page, pageSize));
    }

    [HttpPost("{requestId:guid}/accept")]
    [EnableRateLimiting("messaging-write")]
    public async Task<IActionResult> Accept(
        Guid requestId,
        CancellationToken ct)
    {
        var result = await requests.AcceptAsync(
            CurrentUserId, requestId, ct);

        await NotifyAsync(requestId);

        return Success(result);
    }

    [HttpPost("{requestId:guid}/reject")]
    [EnableRateLimiting("messaging-write")]
    public async Task<IActionResult> Reject(
        Guid requestId,
        CancellationToken ct)
    {
        var result = await requests.RejectAsync(
            CurrentUserId, requestId, ct);

        await NotifyAsync(requestId);

        return Success(result);
    }

    [HttpPost("{requestId:guid}/cancel")]
    [EnableRateLimiting("messaging-write")]
    public async Task<IActionResult> Cancel(
        Guid requestId,
        CancellationToken ct)
    {
        var result = await requests.CancelAsync(
            CurrentUserId, requestId, ct);

        await NotifyAsync(requestId);

        return Success(result);
    }

    private async Task NotifyAsync(Guid requestId)
    {
        try
        {
            var conversationId = await context.MessageRequests
                .AsNoTracking()
                .Where(x => x.Id == requestId)
                .Select(x => (Guid?)x.ConversationId)
                .SingleOrDefaultAsync(CancellationToken.None);

            if (conversationId.HasValue)
            {
                await notifications.NotifyConversationAsync(
                    conversationId.Value,
                    MessagingEventType.MessageRequestChanged,
                    CancellationToken.None);
            }
        }
        catch (Exception exception)
        {
            HttpContext.RequestServices
                .GetRequiredService<
                    ILogger<MessageRequestsController>>()
                .LogWarning(
                    exception,
                    "Message request notification failed.");
        }
    }
}