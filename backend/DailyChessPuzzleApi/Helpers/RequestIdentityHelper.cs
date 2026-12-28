using System.Security.Claims;
using DailyChessPuzzleApi.Exceptions;

namespace DailyChessPuzzleApi.Helpers;

internal static class RequestIdentityHelper
{
    // Parses the claim without changing the caller's identity rules.
    internal static bool TryParseUserIdClaim(
        ClaimsPrincipal principal,
        out int userId)
    {
        var claim = principal.FindFirstValue(
            ClaimTypes.NameIdentifier)
            ?? principal.FindFirstValue("sub");

        return int.TryParse(claim, out userId);
    }

    internal static int? GetOptionalGameUserId(
        HttpContext context,
        string invalidClaimErrorCode,
        string? authenticationRequiredErrorCode = null)
    {
        if (context.User.Identity?.IsAuthenticated != true)
        {
            if (context.Request.Headers.ContainsKey("Authorization"))
            {
                throw new AppException(
                    401,
                    "INVALID_ACCESS_TOKEN");
            }

            if (authenticationRequiredErrorCode is not null)
            {
                throw new AppException(
                    401,
                    authenticationRequiredErrorCode);
            }

            return null;
        }

        if (!TryParseUserIdClaim(
                context.User,
                out var userId) ||
            userId <= 0)
        {
            throw new AppException(
                401,
                invalidClaimErrorCode);
        }

        return userId;
    }
}
