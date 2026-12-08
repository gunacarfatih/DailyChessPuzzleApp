using System.Data;
using System.Security.Claims;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Responses;
using DailyChessPuzzleApi.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[Route("api/profile")]
public sealed class ProfileController(
    ApplicationDbContext db) : ControllerBase
{
    private const int MaxPage = 10000;
    private const int MaxPageSize = 50;
    private const int DefaultPageSize = 20;

    private int CurrentUserId()
    {
        var raw =
            User.FindFirstValue(ClaimTypes.NameIdentifier)
            ?? User.FindFirstValue("sub");

        if (!int.TryParse(raw, out var id) || id <= 0)
        {
            throw new AppException(
                401,
                "USER_ID_NOT_FOUND");
        }

        return id;
    }

    // ---------------------------------------------------------
    // PROFILE PROGRESSION
    // ---------------------------------------------------------

    [HttpGet]
    [EnableRateLimiting("profile")]
    public async Task<IActionResult> Get(
        CancellationToken ct)
    {
        var userId = CurrentUserId();

        var profile = await ProfileProgression.GetAsync(
            db,
            userId,
            ct);

        return Ok(ResponseFactory.Success(
            HttpContext,
            "Profile progression retrieved successfully.",
            profile));
    }

    // ---------------------------------------------------------
    // PROFILE HISTORY
    // ---------------------------------------------------------

    [HttpGet("history")]
    [EnableRateLimiting("profile")]
    public async Task<IActionResult> History(
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = DefaultPageSize,
        CancellationToken ct = default)
    {
        page = Math.Clamp(page, 1, MaxPage);
        pageSize = Math.Clamp(pageSize, 1, MaxPageSize);

        var userId = CurrentUserId();

        var offset = checked((page - 1) * pageSize);

        // Count and page contents must use the same snapshot.
        await using var transaction =
            await db.Database.BeginTransactionAsync(
                IsolationLevel.RepeatableRead,
                ct);

        var query = db.PuzzleAttempts
            .AsNoTracking()
            .Where(x => x.UserId == userId);

        var total = await query.CountAsync(ct);

        var items = await query
            .OrderByDescending(x => x.SubmittedAtUtc)
            .ThenByDescending(x => x.Id)
            .Skip(offset)
            .Take(pageSize)
            .Select(x => new
            {
                x.Id,
                x.PuzzleId,
                x.PlayedOn,
                x.SubmittedAtUtc,
                x.Seconds,
                x.WrongMoves,
                x.UsedHint,
                HintCount = x.HintCount > 0
                    ? x.HintCount
                    : (x.UsedHint ? 1 : 0),
                x.IsScoreDepleted,
                IsSolved = !x.IsScoreDepleted,
                x.Score,

                x.Puzzle!.Rating,
                x.Puzzle.Themes,

                Kind = db.BonusPuzzleAssignments
                    .Any(b => b.PuzzleAttemptId == x.Id)
                        ? "bonus"
                        : "daily",

                Xp = db.ProfileProgress
                    .Where(p =>
                        p.UserId == userId &&
                        p.PuzzleAttemptId == x.Id)
                    .Select(p => (int?)p.Xp)
                    .FirstOrDefault() ?? 0
            })
            .ToListAsync(ct);

        await transaction.CommitAsync(ct);

        return Ok(ResponseFactory.Success(
            HttpContext,
            "Profile history retrieved successfully.",
            new
            {
                page,
                pageSize,
                total,
                items
            }));
    }

    // ---------------------------------------------------------
    // WATCH PUZZLE SOLUTION
    // ---------------------------------------------------------

    [HttpGet("history/{attemptId:int}/watch")]
    [EnableRateLimiting("profile")]
    public async Task<IActionResult> Watch(
        int attemptId,
        CancellationToken ct)
    {
        var userId = CurrentUserId();

        if (attemptId <= 0)
        {
            throw new AppException(
                404,
                "PROFILE_ATTEMPT_NOT_FOUND");
        }

        var puzzle = await db.PuzzleAttempts
            .AsNoTracking()
            .Where(x =>
                x.Id == attemptId &&
                x.UserId == userId)
            .Select(x => new
            {
                x.Id,
                x.PuzzleId,

                x.Puzzle!.Fen,
                x.Puzzle.Moves,
                x.Puzzle.Rating,
                x.Puzzle.Themes,

                x.PlayedOn,
                x.SubmittedAtUtc
            })
            .FirstOrDefaultAsync(ct);

        if (puzzle is null)
        {
            throw new AppException(
                404,
                "PROFILE_ATTEMPT_NOT_FOUND");
        }

        return Ok(ResponseFactory.Success(
            HttpContext,
            "Puzzle solution retrieved successfully.",
            puzzle));
    }
}