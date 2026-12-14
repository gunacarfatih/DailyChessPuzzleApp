using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Practice;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Practice;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Practice;

public sealed class PracticeHistoryService(
    ApplicationDbContext context)
{
    public async Task<PracticeHistoryResponse> GetAsync(
        int userId,
        int page = 1,
        int pageSize = 20,
        PracticePuzzleOutcome? outcome = null,
        CancellationToken cancellationToken = default)
    {
        if (page < 1 ||
            page > 100_000 ||
            pageSize < 1 ||
            pageSize > 100)
        {
            throw new AppException(
                400, "PRACTICE_INVALID_PAGINATION");
        }

        if (outcome.HasValue &&
            !Enum.IsDefined(outcome.Value))
        {
            throw new AppException(
                400, "PRACTICE_INVALID_OUTCOME");
        }

        var query = context.PracticeAttempts
            .AsNoTracking()
            .Where(x => x.UserId == userId);

        if (outcome.HasValue)
        {
            query = query.Where(
                x => x.Outcome == outcome.Value);
        }

        var totalCount = await query.CountAsync(
            cancellationToken);

        var items = await query
            .OrderByDescending(x => x.CompletedAtUtc)
            .ThenByDescending(x => x.Id)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(x => new PracticeHistoryItem(
                x.Id,
                x.SessionId,
                x.PuzzleId,
                x.Rating,
                x.Themes,
                x.Outcome,
                x.WrongMoves,
                x.CorrectMoves,
                x.HintCount,
                x.DurationMilliseconds,
                x.StartedAtUtc,
                x.CompletedAtUtc))
            .ToListAsync(cancellationToken);

        return new PracticeHistoryResponse(
            page,
            pageSize,
            totalCount,
            (long)page * pageSize < totalCount,
            items);
    }
}