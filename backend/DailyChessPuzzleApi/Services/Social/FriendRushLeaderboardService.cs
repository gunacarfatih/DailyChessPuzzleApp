using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Social;
using DailyChessPuzzleApi.Services.Rush;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class FriendRushLeaderboardService(
    ApplicationDbContext context,
    FriendLeaderboardUsers users,
    FriendLeaderboardRanking ranking,
    RushRules rules)
{
    public async Task<FriendLeaderboardResponse> GetAsync(
        int userId,
        int durationSeconds,
        string? period,
        int limit = 100,
        CancellationToken cancellationToken = default)
    {
        if (!rules.IsAllowedDuration(durationSeconds))
        {
            throw new AppException(
                400, "INVALID_RUSH_DURATION");
        }

        FriendLeaderboardRanking.ValidateLimit(limit);

        period = FriendLeaderboardPeriods.Normalize(period);

        var today = DateOnly.FromDateTime(
            DateTime.UtcNow);

        var startDate =
            FriendLeaderboardPeriods.GetStartDate(
                period, today);

        var results = context.RushResults
            .AsNoTracking()
            .Where(x =>
                x.DurationSeconds == durationSeconds &&
                x.CompletionReason != DailyChessPuzzleApi.Models.Rush.RushSessionStatus.Abandoned &&
                x.PlayedOn <= today);

        if (startDate.HasValue)
        {
            results = results.Where(x =>
                x.PlayedOn >= startDate.Value);
        }

        var eligibleResults =
            from result in results

            join user in users.Query(userId)
                on result.UserId equals user.Id

            select new
            {
                result.UserId,
                result.Score,
                user.Username,
                user.CountryCode
            };

        var scores = await eligibleResults
            .GroupBy(x => new
            {
                x.UserId,
                x.Username,
                x.CountryCode
            })
            .Select(group => new FriendLeaderboardScore(
                group.Key.UserId,
                group.Key.Username,
                group.Key.CountryCode,
                (decimal)group.Max(x => x.Score),
                group.Max(x => x.Score)))
            .ToListAsync(cancellationToken);

        return ranking.Create(
            "rush",
            period,
            durationSeconds,
            userId,
            limit,
            scores);
    }
}
