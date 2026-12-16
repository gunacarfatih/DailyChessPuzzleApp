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

    [HttpPost("presence/batch")]
    [EnableRateLimiting("social-presence-batch")]
    [RequestSizeLimit(32768)]
    public async Task<IActionResult> PresenceBatch(
        SocialPresenceBatchRequest request,
        CancellationToken cancellationToken)
    {
        if (request.Targets is null ||
            request.Targets.Count is < 1 or > 50 ||
            request.Targets.Any(target =>
                target is null ||
                string.IsNullOrWhiteSpace(target.Username) ||
                target.Username.Length > 64 ||
                string.IsNullOrWhiteSpace(target.PublicId) ||
                target.PublicId.Length != 43))
        {
            return BadRequest();
        }

        var viewerId = CurrentUserId;

        var results =
            new List<SocialPresenceBatchItemDto>(
                request.Targets.Count);

        var seen = new HashSet<string>(
            StringComparer.Ordinal);

        foreach (var target in request.Targets)
        {
            cancellationToken.ThrowIfCancellationRequested();

            if (!seen.Add(target.PublicId))
                continue;

            try
            {
                var targetId = await targets.ResolveAsync(
                    target,
                    cancellationToken);

                var snapshot = await presence.GetAsync(
                    viewerId,
                    targetId,
                    cancellationToken);

                results.Add(
                    new SocialPresenceBatchItemDto(
                        target.PublicId,
                        snapshot.Status));
            }
            catch (DailyChessPuzzleApi.Exceptions.AppException)
            {
                results.Add(
                    new SocialPresenceBatchItemDto(
                        target.PublicId,
                        DailyChessPuzzleApi.Models.Social
                            .SocialPresenceStatus.Hidden));
            }
        }

        return Success(results);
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