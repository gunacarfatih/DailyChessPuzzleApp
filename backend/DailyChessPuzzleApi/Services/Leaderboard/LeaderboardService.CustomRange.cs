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
        private async Task<LeaderboardPeriodDto> GetCustomRangeAsync(
            DateOnly startDate,
            DateOnly endDate,
            string? country,
            int? userId,
            int limit,
            CancellationToken cancellationToken)
        {
            List<(string ClientId, decimal TotalScore, int SolvedCount)> topEntries;

            var dailyKeys = new List<string>();
            var versionKeys = new List<string>();

            try
            {
                for (var date = startDate;
                     date <= endDate;
                     date = date.AddDays(1))
                {
                    string dailyKey =
                        $"{CachePrefix}:daily:{date:yyyy-MM-dd}:{country ?? "global"}";

                    string versionKey = $"{dailyKey}:version";

                    await EnsureDailyCacheReadyAsync(
                        dailyKey,
                        versionKey,
                        date,
                        country,
                        cancellationToken);

                    dailyKeys.Add(dailyKey);
                    versionKeys.Add(versionKey);
                }

                var versions = new List<long>();

                foreach (var versionKey in versionKeys)
                {
                    versions.Add(
                        await _cacheService.GetVersionAsync(versionKey));
                }

                string versionData = string.Join(",", versions);

                string versionFingerprint = Convert.ToHexString(
                    SHA256.HashData(
                        Encoding.UTF8.GetBytes(versionData)))
                    [..16];

                string rangeKey =
                    $"{CachePrefix}:custom:{startDate:yyyy-MM-dd}:{endDate:yyyy-MM-dd}:{country ?? "global"}:{versionFingerprint}";

                bool cacheExists =
                    await _cacheService.ExistsAsync(rangeKey);

                if (!cacheExists)
                {
                    await _cacheService.RebuildRangeAsync(
                        rangeKey,
                        dailyKeys,
                        CustomRangeCacheDuration);
                }

                topEntries = await GetTopFromCacheAsync(
                    rangeKey,
                    limit,
                    cancellationToken);
            }
            catch (Exception ex) when (
                ex is not OperationCanceledException)
            {
                _logger.LogWarning(
                    ex,
                    "Custom range Redis operation failed. Falling back to PostgreSQL. StartDate: {StartDate}, EndDate: {EndDate}",
                    startDate,
                    endDate);

                topEntries = await GetCustomRangeTopFromDatabaseAsync(
                    startDate,
                    endDate,
                    country,
                    limit,
                    cancellationToken);
            }

            var rankings = await CreateRankingsAsync(
                topEntries,
                cancellationToken);

            var currentUser = userId.HasValue
                ? await GetCustomRangeCurrentUserFromDatabaseAsync(
                    startDate,
                    endDate,
                    country,
                    userId.Value,
                    cancellationToken)
                : null;

            return new LeaderboardPeriodDto
            {
                Period = "custom",
                StartDate = startDate,
                EndDate = endDate,
                Rankings = rankings,
                CurrentUser = currentUser
            };
        }

    }
}
