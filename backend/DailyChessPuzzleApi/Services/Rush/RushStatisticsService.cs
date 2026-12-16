using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Rush;
using DailyChessPuzzleApi.Exceptions;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Rush;

public sealed class RushStatisticsService(
    ApplicationDbContext context,
    RushRules rules)
{
    public async Task<RushStatsResponse> GetStatsAsync(
        int userId,
        int durationSeconds,
        CancellationToken cancellationToken = default)
    {
        if (!rules.IsAllowedDuration(durationSeconds))
            throw new AppException(400, "INVALID_RUSH_DURATION");

        var stats = await context.RushResults
            .AsNoTracking()
            .Where(x =>
                x.UserId == userId &&
                x.DurationSeconds == durationSeconds &&
                x.CompletionReason != DailyChessPuzzleApi.Models.Rush.RushSessionStatus.Abandoned)
            .GroupBy(x => x.UserId)
            .Select(g => new
            {
                TotalGames = g.Count(),
                BestScore = g.Max(x => x.Score),
                TotalSolved = g.Sum(x => x.Score),
                TotalWrongMoves = g.Sum(x => x.WrongMoves),
                AverageScore = g.Average(x => (double)x.Score)
            })
            .SingleOrDefaultAsync(cancellationToken);

        return new RushStatsResponse(
            durationSeconds,
            stats?.TotalGames ?? 0,
            stats?.BestScore ?? 0,
            stats?.TotalSolved ?? 0,
            stats?.TotalWrongMoves ?? 0,
            Math.Round(stats?.AverageScore ?? 0, 2));
    }

    public async Task<RushHistoryResponse> GetHistoryAsync(
        int userId,
        int? durationSeconds,
        int page,
        int pageSize,
        CancellationToken cancellationToken = default)
    {
        if (durationSeconds.HasValue &&
            !rules.IsAllowedDuration(durationSeconds.Value))
        {
            throw new AppException(400, "INVALID_RUSH_DURATION");
        }

        if (page is < 1 or > 10000 ||
            pageSize is < 1 or > 100)
        {
            throw new AppException(400, "INVALID_PAGINATION");
        }

        var query = context.RushResults
            .AsNoTracking()
            .Where(x => x.UserId == userId);

        if (durationSeconds.HasValue)
            query = query.Where(x =>
                x.DurationSeconds == durationSeconds.Value);

        var total = await query.CountAsync(cancellationToken);

        var entries = await query
            .OrderByDescending(x => x.CompletedAtUtc)
            .ThenByDescending(x => x.SessionId)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(x => new RushHistoryEntry(
                x.SessionId,
                x.DurationSeconds,
                x.Score,
                x.WrongMoves,
                x.CompletionReason,
                x.StartedAtUtc,
                x.CompletedAtUtc))
            .ToListAsync(cancellationToken);

        return new RushHistoryResponse(
            page,
            pageSize,
            total,
            entries);
    }
}
