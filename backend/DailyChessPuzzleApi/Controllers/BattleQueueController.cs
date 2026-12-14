using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Services.Battle;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[Route("api/battle/queue")]
[ServiceFilter(typeof(BattleAvailabilityFilter))]
public sealed class BattleQueueController(
    BattleQueueService queue)
    : SocialControllerBase
{
    [HttpPost]
    [EnableRateLimiting("battle-queue")]
    public async Task<IActionResult> Enqueue(
        [FromBody] BattleQueueRequest request,
        CancellationToken cancellationToken)
    {
        var result = await queue.EnqueueAsync(
            CurrentUserId,
            request.DurationSeconds,
            cancellationToken);

        return Success(BattleQueueResponse.From(result));
    }

    [HttpGet]
    [EnableRateLimiting("battle-read")]
    public async Task<IActionResult> Get(
        CancellationToken cancellationToken)
    {
        var entry = await queue.GetAsync(
            CurrentUserId,
            cancellationToken);

        return Success(BattleQueueResponse.FromEntry(entry));
    }

    [HttpDelete("{ticketId:guid}")]
    [EnableRateLimiting("battle-queue")]
    public async Task<IActionResult> Cancel(
        Guid ticketId,
        CancellationToken cancellationToken)
    {
        return Success(
            await queue.CancelAsync(
                CurrentUserId,
                ticketId,
                cancellationToken));
    }
}