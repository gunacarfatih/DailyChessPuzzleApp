using System.Globalization;
using System.Security.Cryptography;
using System.Text;

using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Settings;

using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services
{
    public partial class LeaderboardService
    {
        /// <summary>
        /// Redis kayıtlarını sayfalar halinde okur.
        /// Users tablosunda bulunmayan kullanıcıları atlar.
        /// İstenen sayıda kayıtlı kullanıcı bulunana kadar okumaya devam eder.
        /// </summary>
        private async Task<List<(string ClientId, decimal TotalScore, int SolvedCount)>>
            GetTopFromCacheAsync(
                string cacheKey,
                int limit,
                CancellationToken cancellationToken)
        {
            var result =
                new List<(string ClientId, decimal TotalScore, int SolvedCount)>();

            var addedClientIds = new HashSet<string>(
                StringComparer.Ordinal);

            long offset = 0;

            int pageSize = Math.Max(CachePageSize, limit);

            while (result.Count < limit)
            {
                cancellationToken.ThrowIfCancellationRequested();

                var page = await _cacheService.GetTopAsync(
                    cacheKey,
                    pageSize,
                    offset);

                if (page.Count == 0)
                {
                    break;
                }

                var userIds = page
                    .Select(x => ParseUserId(x.ClientId))
                    .Where(x => x.HasValue)
                    .Select(x => x!.Value)
                    .Distinct()
                    .ToList();

                var registeredUserIds = await _context.Users
                    .AsNoTracking()
                    .Where(x => userIds.Contains(x.Id))
                    .Select(x => x.Id)
                    .ToHashSetAsync(cancellationToken);

                foreach (var entry in page)
                {
                    if (result.Count >= limit)
                    {
                        break;
                    }

                    int? parsedUserId = ParseUserId(entry.ClientId);

                    if (!parsedUserId.HasValue ||
                        !registeredUserIds.Contains(parsedUserId.Value))
                    {
                        continue;
                    }

                    if (!addedClientIds.Add(entry.ClientId))
                    {
                        continue;
                    }

                    result.Add(entry);
                }

                offset = checked(offset + page.Count);

                if (page.Count < pageSize)
                {
                    break;
                }
            }

            return result;
        }

        private async Task EnsureDailyCacheReadyAsync(
            string dailyKey,
            string versionKey,
            DateOnly date,
            string? country,
            CancellationToken cancellationToken)
        {
            bool isReady =
                await _cacheService.IsDailyCacheReadyAsync(dailyKey);

            if (isReady)
            {
                return;
            }

            // Yalnızca Users tablosunda bulunan kullanıcıları cache'e al.
            var entries =
                await (
                    from score in _context.LeaderboardScores.AsNoTracking()
                    join user in _context.Users.AsNoTracking()
                        on score.UserId equals user.Id
                    where
                        score.Period == "daily" &&
                        score.PeriodKey == date.ToString("yyyy-MM-dd") &&
                        score.CountryCode == country
                    select new
                    {
                        score.ClientId,
                        score.TotalScore,
                        score.SolvedCount,
                        score.Revision
                    })
                    .ToListAsync(cancellationToken);

            var cacheEntries = entries
                .Select(x => (
                    x.ClientId,
                    x.TotalScore,
                    x.SolvedCount,
                    x.Revision))
                .ToList();

            await _cacheService.RebuildDailyAsync(
                dailyKey,
                cacheEntries);

            await _cacheService.IncrementVersionAsync(versionKey);

            _logger.LogInformation(
                "Daily leaderboard cache initialized. Date: {Date}, Country: {Country}, UserCount: {UserCount}",
                date,
                country ?? "Global",
                cacheEntries.Count);
        }

        private async Task RebuildCacheAsync(
            string cacheKey,
            string period,
            string periodKey,
            string? country,
            CancellationToken cancellationToken)
        {
            // Cache oluşturulurken de silinmiş kullanıcıları dahil etme.
            var entries = await (
                from score in _context.LeaderboardScores.AsNoTracking()
                join user in _context.Users.AsNoTracking()
                    on score.UserId equals user.Id
                where
                    score.Period == period &&
                    score.PeriodKey == periodKey &&
                    score.CountryCode == country
                select new
                {
                    score.ClientId,
                    score.TotalScore,
                    score.SolvedCount,
                    score.Revision
                })
                .ToListAsync(cancellationToken);

            var cacheEntries = entries
                .Select(x => (
                    x.ClientId,
                    x.TotalScore,
                    x.SolvedCount,
                    x.Revision))
                .ToList();

            await _cacheService.RebuildAsync(
                cacheKey,
                cacheEntries);

            _logger.LogInformation(
                "Leaderboard Redis cache rebuilt. CacheKey: {CacheKey}, UserCount: {UserCount}",
                cacheKey,
                cacheEntries.Count);
        }

    }
}
