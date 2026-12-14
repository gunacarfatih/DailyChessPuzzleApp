using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Services.Social;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[ServiceFilter(typeof(SocialAvailabilityFilter))]
[Route("api/social/privacy")]
public sealed class SocialPrivacyController(
    SocialPrivacyService privacy,
    SocialCommandService commands)
    : SocialControllerBase
{
    [HttpGet]
    [EnableRateLimiting("social-read")]
    public async Task<IActionResult> GetPrivacy(
        CancellationToken cancellationToken)
    {
        return Success(await privacy.GetAsync(
            CurrentUserId,
            cancellationToken));
    }

    [HttpPut]
    [EnableRateLimiting("social-write")]
    public async Task<IActionResult> UpdatePrivacy(
        SocialPrivacyDto request,
        CancellationToken cancellationToken)
    {
        return Success(await commands.UpdatePrivacyAsync(
            CurrentUserId,
            request,
            cancellationToken));
    }
}