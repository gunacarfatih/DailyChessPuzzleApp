using DailyChessPuzzleApi.Services.Messaging;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[Route("api/messaging/unread")]
[ServiceFilter(typeof(MessagingAvailabilityFilter))]
public sealed class UnreadMessagesController(
    UnreadMessagesService unread)
    : SocialControllerBase
{
    [HttpGet]
    [EnableRateLimiting("messaging-read")]
    public async Task<IActionResult> Get(
        CancellationToken ct)
        => Success(await unread.GetAsync(
            CurrentUserId, ct));
}