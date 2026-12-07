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
        public async Task<LeaderboardResponse> GetLeaderboardAsync(
            string? country,
            int? userId,
            int limit,
            DateOnly? startDate,
            DateOnly? endDate,
            string? period,
            CancellationToken cancellationToken = default)
        {
            if (limit <= 0)
            {
                limit = _settings.DefaultLimit;
            }

            if (limit < _settings.MinLimit ||
                limit > _settings.MaxLimit)
            {
                throw new ArgumentException(
                    $"Limit must be between {_settings.MinLimit} and {_settings.MaxLimit}.");
            }

            country = ValidateCountry(country);
            string? requestedPeriod = string.IsNullOrWhiteSpace(period)
                ? null
                : period.Trim().ToLowerInvariant();

            if (requestedPeriod is not null &&
                requestedPeriod is not ("all" or "daily" or "weekly" or "monthly" or "alltime"))
            {
                throw new AppException(400, "INVALID_LEADERBOARD_PERIOD");
            }

            var today = DateOnly.FromDateTime(DateTime.UtcNow);

            if (startDate.HasValue != endDate.HasValue)
            {
                throw new ArgumentException(
                    "StartDate and EndDate must be provided together.");
            }

            if (startDate.HasValue && endDate.HasValue)
            {
                if (startDate.Value > endDate.Value)
                {
                    throw new ArgumentException(
                        "StartDate cannot be later than EndDate.");
                }

                if (endDate.Value > today)
                {
                    throw new ArgumentException(
                        "EndDate cannot be in the future.");
                }

                if (endDate.Value.DayNumber - startDate.Value.DayNumber > 91)
                {
                    throw new AppException(400, "LEADERBOARD_RANGE_TOO_LARGE");
                }
            }

            LeaderboardPeriodDto? daily = null;
            if (requestedPeriod is null or "all" or "daily")
            {
                daily = await GetFixedPeriodAsync(
                    "daily",
                    today.ToString("yyyy-MM-dd"),
                    today,
                    today,
                    country,
                    userId,
                    limit,
                    cancellationToken);
            }

            // Haftalık leaderboard: Pazartesi başlangıçlı ISO hafta.
            int daysSinceMonday =
                ((int)today.DayOfWeek + 6) % 7;

            var weeklyStartDate = today.AddDays(-daysSinceMonday);

            int isoYear = ISOWeek.GetYear(
                today.ToDateTime(TimeOnly.MinValue));

            int isoWeek = ISOWeek.GetWeekOfYear(
                today.ToDateTime(TimeOnly.MinValue));

            string weeklyPeriodKey = $"{isoYear}-W{isoWeek:D2}";

            LeaderboardPeriodDto? weekly = null;
            if (requestedPeriod is null or "all" or "weekly")
            {
                weekly = await GetFixedPeriodAsync(
                    "weekly",
                    weeklyPeriodKey,
                    weeklyStartDate,
                    today,
                    country,
                    userId,
                    limit,
                    cancellationToken);
            }

            var monthlyStartDate = new DateOnly(
                today.Year,
                today.Month,
                1);

            LeaderboardPeriodDto? monthly = null;
            if (requestedPeriod is null or "all" or "monthly")
            {
                monthly = await GetFixedPeriodAsync(
                    "monthly",
                    today.ToString("yyyy-MM"),
                    monthlyStartDate,
                    today,
                    country,
                    userId,
                    limit,
                    cancellationToken);
            }

            LeaderboardPeriodDto? allTime = null;
            if (requestedPeriod is null or "all" or "alltime")
            {
                allTime = await GetFixedPeriodAsync(
                    "alltime",
                    "all",
                    null,
                    today,
                    country,
                    userId,
                    limit,
                    cancellationToken);
            }

            LeaderboardPeriodDto? customRange = null;

            if (startDate.HasValue && endDate.HasValue)
            {
                customRange = await GetCustomRangeAsync(
                    startDate.Value,
                    endDate.Value,
                    country,
                    userId,
                    limit,
                    cancellationToken);
            }

            _logger.LogInformation(
                "Leaderboard data retrieved. Period: {Period}, Country: {Country}, UserId: {UserId}, Limit: {Limit}",
                requestedPeriod ?? "all",
                country ?? "Global",
                userId,
                limit);

            return new LeaderboardResponse
            {
                Daily = daily ?? new LeaderboardPeriodDto(),
                Weekly = weekly ?? new LeaderboardPeriodDto(),
                Monthly = monthly ?? new LeaderboardPeriodDto(),
                AllTime = allTime ?? new LeaderboardPeriodDto(),
                CustomRange = customRange
            };
        }

        public Task<LeaderboardEntryDto?> GetUserStatsAsync(
            int userId,
            CancellationToken cancellationToken = default)
        {
            return GetCurrentUserFromDatabaseAsync(
                "alltime",
                "all",
                country: null,
                userId,
                cancellationToken);
        }

        private async Task<LeaderboardPeriodDto> GetFixedPeriodAsync(
            string period,
            string periodKey,
            DateOnly? startDate,
            DateOnly? endDate,
            string? country,
            int? userId,
            int limit,
            CancellationToken cancellationToken)
        {
            string cacheKey =
                $"{CachePrefix}:{period}:{periodKey}:{country ?? "global"}";

            List<(string ClientId, decimal TotalScore, int SolvedCount)> topEntries;

            try
            {
                bool cacheExists =
                    await _cacheService.ExistsAsync(cacheKey);

                if (!cacheExists)
                {
                    await RebuildCacheAsync(
                        cacheKey,
                        period,
                        periodKey,
                        country,
                        cancellationToken);
                }

                topEntries = await GetTopFromCacheAsync(
                    cacheKey,
                    limit,
                    cancellationToken);

                if (topEntries.Count == 0)
                {
                    await RebuildCacheAsync(
                        cacheKey,
                        period,
                        periodKey,
                        country,
                        cancellationToken);

                    topEntries = await GetTopFromCacheAsync(
                        cacheKey,
                        limit,
                        cancellationToken);
                }
            }
            catch (Exception ex) when (
                ex is not OperationCanceledException)
            {
                _logger.LogWarning(
                    ex,
                    "Redis leaderboard read failed. Falling back to PostgreSQL. CacheKey: {CacheKey}",
                    cacheKey);

                topEntries = await GetTopFromDatabaseAsync(
                    period,
                    periodKey,
                    country,
                    limit,
                    cancellationToken);
            }

            var rankings = await CreateRankingsAsync(
                topEntries,
                cancellationToken);

            LeaderboardEntryDto? currentUser = null;

            if (userId.HasValue)
            {
                currentUser = await GetCurrentUserFromDatabaseAsync(
                    period,
                    periodKey,
                    country,
                    userId.Value,
                    cancellationToken);
            }

            return new LeaderboardPeriodDto
            {
                Period = period,
                StartDate = startDate,
                EndDate = endDate,
                Rankings = rankings,
                CurrentUser = currentUser
            };
        }

    }
}
