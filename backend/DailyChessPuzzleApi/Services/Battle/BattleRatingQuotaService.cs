using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleRatingQuotaService(
    ApplicationDbContext context,
    IOptions<BattleSettings> options)
{
    public async Task<BattleRatingQuotaDto> GetAsync(
        int firstUserId,
        int secondUserId,
        DateOnly ratingDay,
        Guid? excludedMatchId = null,
        CancellationToken cancellationToken = default)
    {
        if (firstUserId <= 0 ||
            secondUserId <= 0 ||
            firstUserId == secondUserId)
        {
            throw new ArgumentException(
                "Invalid Battle player pair.");
        }

        var query = context.BattleMatches
            .AsNoTracking()
            .Where(x =>
                x.Type == BattleMatchType.RankedFriendly &&
                x.RatingDay == ratingDay &&
                (!excludedMatchId.HasValue ||
                    x.Id != excludedMatchId.Value) &&
                (
                    (x.PlayerAId == firstUserId &&
                     x.PlayerBId == secondUserId) ||
                    (x.PlayerAId == secondUserId &&
                     x.PlayerBId == firstUserId)
                ));

        var counts = await query
            .GroupBy(x => x.Status)
            .Select(x => new
            {
                Status = x.Key,
                Count = x.Count()
            })
            .ToListAsync(cancellationToken);

        var completed = counts
            .Where(x =>
                x.Status == BattleMatchStatus.Completed)
            .Sum(x => x.Count);

        var reserved = counts
            .Where(x =>
                x.Status == BattleMatchStatus.Waiting ||
                x.Status == BattleMatchStatus.Active)
            .Sum(x => x.Count);

        var limit =
            options.Value.MaximumDailyRankedFriendlyMatches;

        return new BattleRatingQuotaDto(
            limit,
            completed,
            reserved,
            Math.Max(0, limit - completed - reserved),
            ratingDay,
            ratingDay.AddDays(1).ToDateTime(
                TimeOnly.MinValue,
                DateTimeKind.Utc));
    }

    // Caller must hold both user row locks in the
    // same PostgreSQL transaction used to reserve a match.
    public async Task EnsureAvailableAsync(
        int firstUserId,
        int secondUserId,
        DateOnly ratingDay,
        Guid? excludedMatchId = null,
        CancellationToken cancellationToken = default)
    {
        if (context.Database.CurrentTransaction is null)
        {
            throw new InvalidOperationException(
                "Battle rating quota requires a transaction.");
        }

        var quota = await GetAsync(
            firstUserId,
            secondUserId,
            ratingDay,
            excludedMatchId,
            cancellationToken);

        if (quota.RemainingMatches <= 0)
        {
            throw new AppException(
                409,
                "BATTLE_FRIENDLY_RATING_LIMIT_REACHED");
        }
    }
}