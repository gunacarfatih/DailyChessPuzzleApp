using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Services.Social;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[ServiceFilter(typeof(SocialAvailabilityFilter))]
[Route("api/social/friends")]
public sealed class FriendsController(
    SocialTargetResolver targets,
    SocialCommandService commands,
    SocialListService lists)
    : SocialControllerBase
{
    [HttpGet]
    [EnableRateLimiting("social-read")]
    public async Task<IActionResult> GetFriends(
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        CancellationToken cancellationToken = default)
    {
        return Success(await lists.GetFriendsAsync(
            CurrentUserId,
            page,
            pageSize,
            cancellationToken));
    }

    [HttpPost("remove")]
    [EnableRateLimiting("social-write")]
    public async Task<IActionResult> Remove(
        SocialTargetRequest request,
        CancellationToken cancellationToken)
    {
        var targetId = await targets.ResolveAsync(
            request, cancellationToken);

        await commands.RemoveAsync(
            CurrentUserId,
            targetId,
            cancellationToken);

        return Completed();
    }
}