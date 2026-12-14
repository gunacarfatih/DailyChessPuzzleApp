using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Services.Social;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[Route("api/battle/invitations")]
[ServiceFilter(typeof(BattleAvailabilityFilter))]
[EnableRateLimiting("battle-invitation")]
public sealed class BattleInvitationCommandController(
    BattleInvitationService invitations,
    SocialTargetResolver targets,
    BattleInvitationNotificationService notifications)
    : SocialControllerBase
{
    [HttpPost]
    public async Task<IActionResult> Send(
        [FromBody] BattleSendInvitationRequest request,
        CancellationToken cancellationToken)
    {
        var recipientId = await targets.ResolveAsync(
            request.Target,
            cancellationToken);

        var response = await invitations.SendAsync(
            CurrentUserId,
            recipientId,
            request.Invitation,
            cancellationToken);

        await notifications.NotifyAsync(
            response.InvitationId,
            cancellationToken);

        return Success(response);
    }

    [HttpPost("{invitationId:guid}/accept")]
    public async Task<IActionResult> Accept(
        Guid invitationId,
        CancellationToken cancellationToken)
    {
        var response = await invitations.AcceptAsync(
            CurrentUserId,
            invitationId,
            cancellationToken);

        await notifications.NotifyAsync(
            invitationId,
            cancellationToken);

        return Success(response);
    }

    [HttpPost("{invitationId:guid}/reject")]
    public async Task<IActionResult> Reject(
        Guid invitationId,
        CancellationToken cancellationToken)
    {
        var response = await invitations.RejectAsync(
            CurrentUserId,
            invitationId,
            cancellationToken);

        await notifications.NotifyAsync(
            invitationId,
            cancellationToken);

        return Success(response);
    }

    [HttpPost("{invitationId:guid}/cancel")]
    public async Task<IActionResult> Cancel(
        Guid invitationId,
        CancellationToken cancellationToken)
    {
        var response = await invitations.CancelAsync(
            CurrentUserId,
            invitationId,
            cancellationToken);

        await notifications.NotifyAsync(
            invitationId,
            cancellationToken);

        return Success(response);
    }
}