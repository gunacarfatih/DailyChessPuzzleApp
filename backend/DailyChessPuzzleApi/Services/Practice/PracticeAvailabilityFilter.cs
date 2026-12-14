using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Settings;
using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Practice;

public sealed class PracticeAvailabilityFilter(
    IOptions<PracticeSettings> options)
    : IAsyncActionFilter
{
    public async Task OnActionExecutionAsync(
        ActionExecutingContext context,
        ActionExecutionDelegate next)
    {
        if (!options.Value.Enabled)
        {
            throw new AppException(
                503, "PRACTICE_UNAVAILABLE");
        }

        await next();
    }
}