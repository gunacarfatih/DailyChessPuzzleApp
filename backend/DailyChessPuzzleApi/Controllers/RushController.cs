using System.Security.Claims;
using DailyChessPuzzleApi.DTOs.Rush;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Responses;
using DailyChessPuzzleApi.Services.Rush;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Route("api/rush")]
public sealed class RushController(
    IRushService rushService,
    RushLeaderboardService leaderboard,
    RushStatisticsService statistics) : ControllerBase
{
    [HttpPost("start")]
    [EnableRateLimiting("puzzle-write")]
    public async Task<IActionResult> Start(
        [FromBody] RushStartRequest request,
        [FromQuery] string? clientId,
        CancellationToken cancellationToken)
    {
        var userId = GetUserId();

        clientId = ValidateClientId(userId, clientId);

        var response = await rushService.StartAsync(
            request.DurationSeconds,
            userId,
            clientId,
            cancellationToken);

        return Ok(ResponseFactory.Success(
            HttpContext,
            "Rush session started successfully.",
            response));
    }

    [HttpGet("{sessionId:guid}")]
    [EnableRateLimiting("puzzle-read")]
    public async Task<IActionResult> GetSession(
        Guid sessionId,
        [FromQuery] string? clientId,
        CancellationToken cancellationToken)
    {
        var userId = GetUserId();

        clientId = ValidateClientId(userId, clientId);

        var response = await rushService.GetAsync(
            sessionId,
            userId,
            clientId,
            cancellationToken);

        return Ok(ResponseFactory.Success(
            HttpContext,
            "Rush session retrieved successfully.",
            response));
    }

    [HttpPost("{sessionId:guid}/move")]
    [EnableRateLimiting("puzzle-move")]
    public async Task<IActionResult> Move(
        Guid sessionId,
        [FromBody] RushMoveRequest request,
        [FromQuery] string? clientId,
        CancellationToken cancellationToken)
    {
        var userId = GetUserId();

        clientId = ValidateClientId(userId, clientId);

        var response = await rushService.SubmitMoveAsync(
            sessionId,
            userId,
            clientId,
            request,
            cancellationToken);

        return Ok(ResponseFactory.Success(
            HttpContext,
            "Rush move processed successfully.",
            response));
    }

    [HttpPost("{sessionId:guid}/abandon")]
    [EnableRateLimiting("puzzle-write")]
    public async Task<IActionResult> Abandon(
        Guid sessionId,
        [FromQuery] string? clientId,
        CancellationToken cancellationToken)
    {
        var userId = GetUserId();

        clientId = ValidateClientId(userId, clientId);

        var response = await rushService.AbandonAsync(
            sessionId,
            userId,
            clientId,
            cancellationToken);

        return Ok(ResponseFactory.Success(
            HttpContext,
            "Rush session ended successfully.",
            response));
    }

    [HttpGet("leaderboard")]
    [EnableRateLimiting("puzzle-read")]
    public async Task<IActionResult> GetLeaderboard(
        CancellationToken cancellationToken,
        [FromQuery] int durationSeconds = 180,
        [FromQuery] string period = "alltime",
        [FromQuery] string? country = null,
        [FromQuery] int limit = 50)
    {
        var response = await leaderboard.GetAsync(
            durationSeconds,
            period,
            country,
            GetUserId(),
            limit,
            cancellationToken);

        return Ok(ResponseFactory.Success(
            HttpContext,
            "Rush leaderboard retrieved successfully.",
            response));
    }

    [Authorize]
    [HttpGet("stats")]
    [EnableRateLimiting("puzzle-read")]
    public async Task<IActionResult> GetStats(
        CancellationToken cancellationToken,
        [FromQuery] int durationSeconds = 180)
    {
        var response = await statistics.GetStatsAsync(
            GetUserId(true)!.Value,
            durationSeconds,
            cancellationToken);

        return Ok(ResponseFactory.Success(
            HttpContext,
            "Rush statistics retrieved successfully.",
            response));
    }

    [Authorize]
    [HttpGet("history")]
    [EnableRateLimiting("puzzle-read")]
    public async Task<IActionResult> GetHistory(
        CancellationToken cancellationToken,
        [FromQuery] int? durationSeconds = null,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20)
    {
        var response = await statistics.GetHistoryAsync(
            GetUserId(true)!.Value,
            durationSeconds,
            page,
            pageSize,
            cancellationToken);

        return Ok(ResponseFactory.Success(
            HttpContext,
            "Rush history retrieved successfully.",
            response));
    }

    private int? GetUserId(bool required = false)
    {
        if (User.Identity?.IsAuthenticated != true)
        {
            if (Request.Headers.ContainsKey("Authorization"))
                throw new AppException(401, "INVALID_ACCESS_TOKEN");

            if (required)
                throw new AppException(401, "AUTHENTICATION_REQUIRED");

            return null;
        }

        var claim = User.FindFirstValue(ClaimTypes.NameIdentifier)
            ?? User.FindFirstValue("sub");

        if (!int.TryParse(claim, out int id) || id <= 0)
            throw new AppException(401, "USER_ID_NOT_FOUND");

        return id;
    }

    private static string? ValidateClientId(
        int? userId,
        string? clientId)
    {
        clientId = string.IsNullOrWhiteSpace(clientId)
            ? null
            : clientId.Trim();

        if (clientId?.Length > 100)
            throw new AppException(400, "CLIENT_ID_TOO_LONG");

        if (!userId.HasValue && clientId == null)
            throw new AppException(400, "CLIENT_ID_REQUIRED");

        return userId.HasValue ? null : clientId;
    }
}
