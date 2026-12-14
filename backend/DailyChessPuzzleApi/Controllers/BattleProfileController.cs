using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Battle;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[Route("api/battle/profile")]
[ServiceFilter(typeof(BattleAvailabilityFilter))]
[EnableRateLimiting("battle-read")]
public sealed class BattleProfileController(
    BattleProfileService profiles,
    BattleHistoryService history)
    : SocialControllerBase
{
    [HttpGet]
    public async Task<IActionResult> GetProfile(
        CancellationToken cancellationToken)
    {
        return Success(
            await profiles.GetAsync(
                CurrentUserId,
                cancellationToken));
    }

    [HttpGet("history")]
    public async Task<IActionResult> GetHistory(
        CancellationToken cancellationToken,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        [FromQuery] BattleMatchType? type = null)
    {
        return Success(
            await history.GetAsync(
                CurrentUserId,
                page,
                pageSize,
                type,
                cancellationToken));
    }
}