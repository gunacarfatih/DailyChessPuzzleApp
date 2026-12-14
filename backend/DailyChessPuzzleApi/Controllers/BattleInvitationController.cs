using DailyChessPuzzleApi.Services.Battle;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[Route("api/battle/invitations")]
[ServiceFilter(typeof(BattleAvailabilityFilter))]
[EnableRateLimiting("battle-read")]
public sealed class BattleInvitationController(
    BattleInvitationQueryService queries,
    BattleInvitationListService lists)
    : SocialControllerBase
{
    [HttpGet("{invitationId:guid}")]
    public async Task<IActionResult> Get(
        Guid invitationId,
        CancellationToken cancellationToken)
    {
        return Success(
            await queries.GetAsync(
                CurrentUserId,
                invitationId,
                cancellationToken));
    }

    [HttpGet("incoming")]
    public async Task<IActionResult> Incoming(
        CancellationToken cancellationToken)
    {
        return Success(
            await lists.GetPendingAsync(
                CurrentUserId,
                true,
                cancellationToken));
    }

    [HttpGet("outgoing")]
    public async Task<IActionResult> Outgoing(
        CancellationToken cancellationToken)
    {
        return Success(
            await lists.GetPendingAsync(
                CurrentUserId,
                false,
                cancellationToken));
    }
}