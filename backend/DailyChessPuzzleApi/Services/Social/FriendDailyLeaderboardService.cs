using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class FriendDailyLeaderboardService(
    ApplicationDbContext context,
    FriendLeaderboardUsers users,
    FriendLeaderboardRanking ranking)
{
    public async Task<FriendLeaderboardResponse> GetAsync(
        int userId,
        string? period,
        int limit = 100,
        CancellationToken cancellationToken = default)
    {
        FriendLeaderboardRanking.ValidateLimit(limit);

        period = FriendLeaderboardPeriods.Normalize(period);

        var today = DateOnly.FromDateTime(
            DateTime.UtcNow);

        var periodKey =
            FriendLeaderboardPeriods.GetPeriodKey(
                period, today);

        var scores = await (
            from score in context.LeaderboardScores
                .AsNoTracking()

            join user in users.Query(userId)
                on score.UserId equals (int?)user.Id

            where score.Period == period &&
                  score.PeriodKey == periodKey &&
                  score.CountryCode == null

            select new FriendLeaderboardScore(
                user.Id,
                user.Username,
                user.CountryCode,
                score.TotalScore,
                score.SolvedCount))
            .ToListAsync(cancellationToken);

        return ranking.Create(
            "daily",
            period,
            null,
            userId,
            limit,
            scores);
    }
}