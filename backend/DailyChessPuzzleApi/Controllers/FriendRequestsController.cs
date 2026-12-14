using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Services.Social;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[ServiceFilter(typeof(SocialAvailabilityFilter))]
[Route("api/social/friend-requests")]
public sealed class FriendRequestsController(
    SocialTargetResolver targets,
    SocialCommandService commands,
    SocialRequestCommandService responses,
    SocialListService lists)
    : SocialControllerBase
{
    [HttpPost]
    [EnableRateLimiting("social-request")]
    public async Task<IActionResult> Send(
        SocialTargetRequest request,
        CancellationToken cancellationToken)
    {
        var targetId = await targets.ResolveAsync(
            request, cancellationToken);

        return Success(await commands.SendAsync(
            CurrentUserId,
            targetId,
            cancellationToken));
    }

    [HttpGet("incoming")]
    [EnableRateLimiting("social-read")]
    public async Task<IActionResult> Incoming(
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        CancellationToken cancellationToken = default)
    {
        return Success(await lists.GetIncomingRequestsAsync(
            CurrentUserId,
            page,
            pageSize,
            cancellationToken));
    }

    [HttpGet("outgoing")]
    [EnableRateLimiting("social-read")]
    public async Task<IActionResult> Outgoing(
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        CancellationToken cancellationToken = default)
    {
        return Success(await lists.GetOutgoingRequestsAsync(
            CurrentUserId,
            page,
            pageSize,
            cancellationToken));
    }

    [HttpPost("{requestId:guid}/accept")]
    [EnableRateLimiting("social-write")]
    public async Task<IActionResult> Accept(
        Guid requestId,
        CancellationToken cancellationToken)
    {
        return Success(await responses.AcceptAsync(
            CurrentUserId,
            requestId,
            cancellationToken));
    }

    [HttpPost("{requestId:guid}/reject")]
    [EnableRateLimiting("social-write")]
    public async Task<IActionResult> Reject(
        Guid requestId,
        CancellationToken cancellationToken)
    {
        return Success(await responses.RejectAsync(
            CurrentUserId,
            requestId,
            cancellationToken));
    }

    [HttpPost("{requestId:guid}/cancel")]
    [EnableRateLimiting("social-write")]
    public async Task<IActionResult> Cancel(
        Guid requestId,
        CancellationToken cancellationToken)
    {
        return Success(await responses.CancelAsync(
            CurrentUserId,
            requestId,
            cancellationToken));
    }
}