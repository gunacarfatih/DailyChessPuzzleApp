using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Services.Messaging;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[Route("api/messaging/conversations/{conversationId:guid}/receipts")]
[ServiceFilter(typeof(MessagingAvailabilityFilter))]
public sealed class MessageReceiptsController(
    IMessageReceiptService receipts,
    MessagingChangeDispatcher notifications)
    : SocialControllerBase
{
    [HttpGet]
    [EnableRateLimiting("messaging-read")]
    public async Task<IActionResult> Get(
        Guid conversationId,
        CancellationToken ct)
        => Success(await receipts.GetAsync(
            CurrentUserId, conversationId, ct));

    [HttpPost("delivered")]
    [EnableRateLimiting("messaging-receipt")]
    public async Task<IActionResult> Delivered(
        Guid conversationId,
        UpdateMessageReceiptRequest request,
        CancellationToken ct)
    {
        var result = await receipts.MarkDeliveredAsync(
            CurrentUserId,
            conversationId,
            request.Sequence,
            ct);

        await NotifyAsync(conversationId);

        return Success(result);
    }

    [HttpPost("read")]
    [EnableRateLimiting("messaging-receipt")]
    public async Task<IActionResult> Read(
        Guid conversationId,
        UpdateMessageReceiptRequest request,
        CancellationToken ct)
    {
        var result = await receipts.MarkReadAsync(
            CurrentUserId,
            conversationId,
            request.Sequence,
            ct);

        await NotifyAsync(conversationId);

        return Success(result);
    }

    private async Task NotifyAsync(Guid conversationId)
    {
        await notifications.NotifyUserAsync(
            CurrentUserId,
            conversationId,
            MessagingEventType.ReceiptChanged,
            CancellationToken.None);

        await notifications.NotifyConversationAsync(
            conversationId,
            MessagingEventType.ReceiptChanged,
            CancellationToken.None);
    }
}