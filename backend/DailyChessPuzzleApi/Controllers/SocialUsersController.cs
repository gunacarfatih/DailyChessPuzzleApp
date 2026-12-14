using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Services.Social;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[ServiceFilter(typeof(SocialAvailabilityFilter))]
[Route("api/social/users")]
public sealed class SocialUsersController(
    SocialUserDirectory directory,
    SocialTargetResolver targets,
    IFriendshipService friendships,
    SocialPresenceService presence,
    UserReportService reports)
    : SocialControllerBase
{
    [HttpGet("search")]
    [EnableRateLimiting("social-search")]
    public async Task<IActionResult> Search(
        [FromQuery] string? query,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        CancellationToken cancellationToken = default)
    {
        return Success(await directory.SearchAsync(
            CurrentUserId,
            query,
            page,
            pageSize,
            cancellationToken));
    }

    [HttpPost("relationship")]
    [EnableRateLimiting("social-read")]
    public async Task<IActionResult> Relationship(
        SocialTargetRequest request,
        CancellationToken cancellationToken)
    {
        var targetId = await targets.ResolveAsync(
            request, cancellationToken);

        return Success(await friendships.GetRelationshipAsync(
            CurrentUserId,
            targetId,
            cancellationToken));
    }

    [HttpPost("presence")]
    [EnableRateLimiting("social-read")]
    public async Task<IActionResult> Presence(
        SocialTargetRequest request,
        CancellationToken cancellationToken)
    {
        var targetId = await targets.ResolveAsync(
            request, cancellationToken);

        return Success(await presence.GetAsync(
            CurrentUserId,
            targetId,
            cancellationToken));
    }

    [HttpPost("report")]
    [EnableRateLimiting("social-report")]
    public async Task<IActionResult> Report(
        UserReportRequest request,
        CancellationToken cancellationToken)
    {
        var targetId = await targets.ResolveAsync(
            request.Target, cancellationToken);

        return Success(await reports.ReportAsync(
            CurrentUserId,
            targetId,
            request.Reason,
            request.Description,
            cancellationToken));
    }
}