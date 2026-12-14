using System.Security.Claims;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Settings;
using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class MessagingAvailabilityFilter(
    ApplicationDbContext context,
    IOptions<MessagingSettings> messagingOptions,
    IOptions<SocialSettings> socialOptions)
    : IAsyncActionFilter
{
    public async Task OnActionExecutionAsync(
        ActionExecutingContext filterContext,
        ActionExecutionDelegate next)
    {
        if (!messagingOptions.Value.Enabled ||
            !socialOptions.Value.Enabled)
        {
            throw new AppException(
                503, "MESSAGING_FEATURE_UNAVAILABLE");
        }

        var principal = filterContext.HttpContext.User;

        var claim = principal.FindFirstValue(
            ClaimTypes.NameIdentifier)
            ?? principal.FindFirstValue("sub");

        if (principal.Identity?.IsAuthenticated != true ||
            !int.TryParse(claim, out var userId) ||
            userId <= 0)
        {
            throw new AppException(
                401, "INVALID_ACCESS_TOKEN");
        }

        var exists = await context.Users
            .AsNoTracking()
            .AnyAsync(
                x => x.Id == userId &&
                     x.EmailVerified,
                filterContext.HttpContext.RequestAborted);

        if (!exists)
        {
            throw new AppException(
                401, "INVALID_ACCESS_TOKEN");
        }

        await next();
    }
}