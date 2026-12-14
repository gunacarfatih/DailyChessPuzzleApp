using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Services.Social;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[ServiceFilter(typeof(SocialAvailabilityFilter))]
[Route("api/social/blocks")]
public sealed class SocialBlocksController(
    SocialTargetResolver targets,
    SocialCommandService commands,
    SocialListService lists)
    : SocialControllerBase
{
    [HttpGet]
    [EnableRateLimiting("social-read")]
    public async Task<IActionResult> GetBlockedUsers(
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        CancellationToken cancellationToken = default)
    {
        return Success(await lists.GetBlockedUsersAsync(
            CurrentUserId,
            page,
            pageSize,
            cancellationToken));
    }

    [HttpPost]
    [EnableRateLimiting("social-write")]
    public async Task<IActionResult> Block(
        SocialTargetRequest request,
        CancellationToken cancellationToken)
    {
        var targetId = await targets.ResolveAsync(
            request, cancellationToken);

        await commands.BlockAsync(
            CurrentUserId,
            targetId,
            cancellationToken);

        return Completed();
    }

    [HttpPost("remove")]
    [EnableRateLimiting("social-write")]
    public async Task<IActionResult> Unblock(
        SocialTargetRequest request,
        CancellationToken cancellationToken)
    {
        var targetId = await targets.ResolveAsync(
            request, cancellationToken);

        await commands.UnblockAsync(
            CurrentUserId,
            targetId,
            cancellationToken);

        return Completed();
    }
}