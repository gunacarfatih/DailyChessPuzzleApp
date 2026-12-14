using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Services.Messaging;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[Route("api/messaging/conversations/{conversationId:guid}/typing")]
[ServiceFilter(typeof(MessagingAvailabilityFilter))]
public sealed class MessageTypingController(
    MessageTypingService typing)
    : SocialControllerBase
{
    [HttpGet]
    [EnableRateLimiting("messaging-typing")]
    public async Task<IActionResult> Get(
        Guid conversationId,
        CancellationToken ct)
        => Success(await typing.GetAsync(
            CurrentUserId, conversationId, ct));

    [HttpPut]
    [EnableRateLimiting("messaging-typing")]
    public async Task<IActionResult> Update(
        Guid conversationId,
        UpdateTypingRequest request,
        CancellationToken ct)
    {
        await typing.UpdateAsync(
            CurrentUserId,
            conversationId,
            request.IsTyping,
            ct);

        return Completed();
    }
}