using System.Security.Claims;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Settings;
using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleAvailabilityFilter(
    ApplicationDbContext context,
    IOptions<BattleSettings> options)
    : IAsyncActionFilter
{
    public async Task OnActionExecutionAsync(
        ActionExecutingContext filterContext,
        ActionExecutionDelegate next)
    {
        if (!options.Value.Enabled)
        {
            throw new AppException(
                503, "BATTLE_UNAVAILABLE");
        }

        var principal = filterContext.HttpContext.User;

        var claim = principal.FindFirstValue(
            ClaimTypes.NameIdentifier)
            ?? principal.FindFirstValue("sub");

        if (!int.TryParse(claim, out var userId) ||
            userId <= 0)
        {
            throw new AppException(
                401, "INVALID_ACCESS_TOKEN");
        }

        var valid = await context.Users
            .AsNoTracking()
            .AnyAsync(
                x => x.Id == userId &&
                     x.EmailVerified,
                filterContext.HttpContext.RequestAborted);

        if (!valid)
        {
            throw new AppException(
                401, "INVALID_ACCESS_TOKEN");
        }

        await next();
    }
}