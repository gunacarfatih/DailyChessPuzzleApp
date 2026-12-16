using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Rush;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Services.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Rush;

public sealed class RushLeaderboardService(
    ApplicationDbContext context,
    RushRules rules,
    IPublicIdService publicIdService)
{
    public async Task<RushLeaderboardResponse> GetAsync(
        int durationSeconds,
        string? period,
        string? country,
        int? userId,
        int limit,
        CancellationToken cancellationToken = default)
    {
        if (!rules.IsAllowedDuration(durationSeconds))
            throw new AppException(400, "INVALID_RUSH_DURATION");

        if (limit is < 1 or > 100)
            throw new AppException(400, "INVALID_LIMIT");

        period = RushLeaderboardPeriods.Normalize(period);

        country = string.IsNullOrWhiteSpace(country)
            ? null
            : country.Trim().ToUpperInvariant();

        if (country != null &&
            (country.Length != 2 ||
             country.Any(c => c < 'A' || c > 'Z')))
        {
            throw new AppException(400, "INVALID_COUNTRY_CODE");
        }

        var today = DateOnly.FromDateTime(DateTime.UtcNow);

        var startDate =
            RushLeaderboardPeriods.GetStartDate(period, today);

        var query = context.RushResults
            .AsNoTracking()
            .Where(x =>
                x.DurationSeconds == durationSeconds &&
                x.CompletionReason != DailyChessPuzzleApi.Models.Rush.RushSessionStatus.Abandoned &&
                x.PlayedOn <= today);

        if (startDate.HasValue)
            query = query.Where(x =>
                x.PlayedOn >= startDate.Value);

        if (country != null)
            query = query.Where(x =>
                x.CountryCode == country);

        var bestScores = query
            .GroupBy(x => x.UserId)
            .Select(g => new
            {
                UserId = g.Key,
                Score = g.Max(x => x.Score)
            });

        var ranked =
            from score in bestScores
            join user in context.Users.AsNoTracking()
                on score.UserId equals user.Id
            select new
            {
                score.UserId,
                score.Score,
                user.Username,
                user.CountryCode
            };

        var top = await ranked
            .OrderByDescending(x => x.Score)
            .ThenBy(x => x.UserId)
            .Take(limit)
            .ToListAsync(cancellationToken);

        var entries = new List<RushLeaderboardEntry>();

        int rank = 0;
        int? previousScore = null;

        for (int i = 0; i < top.Count; i++)
        {
            var item = top[i];

            if (previousScore != item.Score)
                rank = i + 1;

            entries.Add(new RushLeaderboardEntry(
                rank,
                publicIdService.Generate(item.UserId),
                item.Username,
                country ?? item.CountryCode,
                item.Score));

            previousScore = item.Score;
        }

        RushLeaderboardEntry? currentUser = null;

        if (userId.HasValue)
        {
            var publicId =
                publicIdService.Generate(userId.Value);

            currentUser = entries.FirstOrDefault(
                x => x.PublicId == publicId);

            if (currentUser == null)
            {
                var own = await ranked
                    .FirstOrDefaultAsync(
                        x => x.UserId == userId.Value,
                        cancellationToken);

                if (own != null)
                {
                    var higher = await ranked.CountAsync(
                        x => x.Score > own.Score,
                        cancellationToken);

                    currentUser = new RushLeaderboardEntry(
                        higher + 1,
                        publicIdService.Generate(own.UserId),
                        own.Username,
                        country ?? own.CountryCode,
                        own.Score);
                }
            }
        }

        return new RushLeaderboardResponse(
            durationSeconds,
            period,
            country,
            entries,
            currentUser);
    }
}
