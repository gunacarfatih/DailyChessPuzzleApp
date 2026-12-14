using System.Security.Claims;
using DailyChessPuzzleApi.DTOs.Practice;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Practice;
using DailyChessPuzzleApi.Responses;
using DailyChessPuzzleApi.Services.Practice;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Route("api/practice")]
[ServiceFilter(typeof(PracticeAvailabilityFilter))]
public sealed class PracticeController(
    IPracticeService service,
    PracticeStatisticsService statistics,
    PracticeThemeStatisticsService themeStatistics,
    PracticeHistoryService history,
    PracticeThemeInsightsService insights)
    : ControllerBase
{
    [HttpPost("start")]
    [EnableRateLimiting("puzzle-write")]
    public Task<IActionResult> Start(
        [FromBody] PracticeStartRequest request,
        [FromQuery] string? clientId,
        CancellationToken cancellationToken)
        => ExecuteAsync(async () =>
        {
            var userId = GetUserId();

            return await service.StartAsync(
                request,
                userId,
                ValidateClientId(userId, clientId),
                cancellationToken);
        });

    [HttpGet("{sessionId:guid}")]
    [EnableRateLimiting("puzzle-read")]
    public Task<IActionResult> Get(
        Guid sessionId,
        [FromQuery] string? clientId,
        CancellationToken cancellationToken)
        => ExecuteAsync(async () =>
        {
            var userId = GetUserId();

            return await service.GetAsync(
                sessionId,
                userId,
                ValidateClientId(userId, clientId),
                cancellationToken);
        });

    [HttpPost("{sessionId:guid}/action")]
    [EnableRateLimiting("puzzle-move")]
    public Task<IActionResult> Apply(
        Guid sessionId,
        [FromBody] PracticeActionRequest request,
        [FromQuery] string? clientId,
        CancellationToken cancellationToken)
        => ExecuteAsync(async () =>
        {
            var userId = GetUserId();

            return await service.ApplyAsync(
                sessionId,
                userId,
                ValidateClientId(userId, clientId),
                request,
                cancellationToken);
        });

    [HttpGet("themes")]
    [EnableRateLimiting("puzzle-read")]
    public IActionResult Themes()
        => Ok(ResponseFactory.Success(
            HttpContext,
            "Practice themes retrieved.",
            PracticeThemeCatalog.GetAll()));

    [Authorize]
    [HttpGet("stats")]
    [EnableRateLimiting("puzzle-read")]
    public Task<IActionResult> Stats(
        CancellationToken cancellationToken)
        => ExecuteAsync(async () =>
            await statistics.GetAsync(
                RequireUserId(),
                cancellationToken));

    [Authorize]
    [HttpGet("stats/themes")]
    [EnableRateLimiting("puzzle-read")]
    public Task<IActionResult> ThemeStats(
        CancellationToken cancellationToken)
        => ExecuteAsync(async () =>
            await themeStatistics.GetAsync(
                RequireUserId(),
                cancellationToken));

    [Authorize]
    [HttpGet("stats/insights")]
    [EnableRateLimiting("puzzle-read")]
    public Task<IActionResult> Insights(
        CancellationToken cancellationToken)
        => ExecuteAsync(async () =>
            await insights.GetAsync(
                RequireUserId(),
                cancellationToken));

    [Authorize]
    [HttpGet("history")]
    [EnableRateLimiting("puzzle-read")]
    public Task<IActionResult> History(
        CancellationToken cancellationToken,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        [FromQuery] PracticePuzzleOutcome? outcome = null)
        => ExecuteAsync(async () =>
            await history.GetAsync(
                RequireUserId(),
                page,
                pageSize,
                outcome,
                cancellationToken));

    private async Task<IActionResult> ExecuteAsync<T>(
        Func<Task<T>> action)
    {
        var result = await action();

        return Ok(ResponseFactory.Success(
            HttpContext,
            "Practice request completed.",
            result));
    }

    private int? GetUserId()
    {
        if (User.Identity?.IsAuthenticated != true)
        {
            if (Request.Headers.ContainsKey("Authorization"))
            {
                throw new AppException(
                    401, "INVALID_ACCESS_TOKEN");
            }

            return null;
        }

        var value = User.FindFirstValue(
            ClaimTypes.NameIdentifier)
            ?? User.FindFirstValue("sub");

        if (!int.TryParse(value, out var id) || id <= 0)
        {
            throw new AppException(
                401, "INVALID_ACCESS_TOKEN");
        }

        return id;
    }

    private int RequireUserId()
        => GetUserId()
            ?? throw new AppException(
                401, "INVALID_ACCESS_TOKEN");

    private static string? ValidateClientId(
        int? userId, string? clientId)
    {
        if (userId.HasValue)
            return null;

        var value = clientId?.Trim();

        if (string.IsNullOrWhiteSpace(value) ||
            value.Length > 100)
        {
            throw new AppException(
                400, "PRACTICE_INVALID_CLIENT_ID");
        }

        return value;
    }
}