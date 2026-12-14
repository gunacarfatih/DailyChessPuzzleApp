using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Services.Battle;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[Route("api/battle")]
[ServiceFilter(typeof(BattleAvailabilityFilter))]
public sealed class BattleController(
    IBattleService battle)
    : SocialControllerBase
{
    [HttpGet("active")]
    [EnableRateLimiting("battle-read")]
    public async Task<IActionResult> GetActive(
        CancellationToken cancellationToken)
    {
        return Success(
            await battle.GetActiveAsync(
                CurrentUserId,
                cancellationToken));
    }

    [HttpGet("matches/{matchId:guid}")]
    [EnableRateLimiting("battle-read")]
    public async Task<IActionResult> GetMatch(
        Guid matchId,
        CancellationToken cancellationToken)
    {
        return Success(
            await battle.GetAsync(
                CurrentUserId,
                matchId,
                cancellationToken));
    }

    [HttpPost("matches/{matchId:guid}/ready")]
    [EnableRateLimiting("battle-write")]
    public async Task<IActionResult> Ready(
        Guid matchId,
        CancellationToken cancellationToken)
    {
        return Success(
            await battle.ReadyAsync(
                CurrentUserId,
                matchId,
                cancellationToken));
    }

    [HttpPost("matches/{matchId:guid}/actions")]
    [EnableRateLimiting("battle-action")]
    public async Task<IActionResult> Apply(
        Guid matchId,
        [FromBody] BattleActionRequest request,
        CancellationToken cancellationToken)
    {
        return Success(
            await battle.ApplyAsync(
                CurrentUserId,
                matchId,
                request,
                cancellationToken));
    }
}