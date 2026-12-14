using DailyChessPuzzleApi.Services.Social;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[ServiceFilter(typeof(SocialAvailabilityFilter))]
[Route("api/social/leaderboard")]
public sealed class FriendLeaderboardController(
    FriendLeaderboardService leaderboard)
    : SocialControllerBase
{
    [HttpGet]
    [EnableRateLimiting("leaderboard")]
    public async Task<IActionResult> GetLeaderboard(
        [FromQuery] string? mode = "daily",
        [FromQuery] string? period = "daily",
        [FromQuery] int? durationSeconds = null,
        [FromQuery] int limit = 100,
        CancellationToken cancellationToken = default)
    {
        return Success(await leaderboard.GetAsync(
            CurrentUserId,
            mode,
            period,
            durationSeconds,
            limit,
            cancellationToken));
    }
}