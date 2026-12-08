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
        private async Task<List<(string ClientId, decimal TotalScore, int SolvedCount)>>
            GetCustomRangeTopFromDatabaseAsync(
                DateOnly startDate,
                DateOnly endDate,
                string? country,
                int limit,
                CancellationToken cancellationToken)
        {
            // Guest kullanıcıların UserId değeri olmadığı için
            // yalnızca kayıtlı kullanıcılarla eşleşen attempt kayıtları alınır.
            var query =
                from attempt in _context.PuzzleAttempts.AsNoTracking()
                join user in _context.Users.AsNoTracking()
                    on attempt.UserId equals (int?)user.Id
                where
                    attempt.PlayedOn >= startDate &&
                    attempt.PlayedOn <= endDate
                select new
                {
                    UserId = user.Id,
                    attempt.Score,
                    attempt.IsScoreDepleted,
                    attempt.CountryCode
                };

            if (country != null)
            {
                query = query.Where(x => x.CountryCode == country);
            }

            var entries = await query
                .GroupBy(x => x.UserId)
                .Select(group => new
                {
                    UserId = group.Key,
                    TotalScore = group.Sum(x => x.Score),
                    SolvedCount = group.Count(x => !x.IsScoreDepleted && x.Score > 0m)
                })
                .OrderByDescending(x => x.TotalScore)
                .ThenBy(x => "user:" + x.UserId)
                .Take(limit)
                .ToListAsync(cancellationToken);

            return entries
                .Select(x => (
                    ClientId: $"user:{x.UserId}",
                    x.TotalScore,
                    x.SolvedCount))
                .ToList();
        }

        private async Task<LeaderboardEntryDto?>
            GetCustomRangeCurrentUserFromDatabaseAsync(
                DateOnly startDate,
                DateOnly endDate,
                string? country,
                int userId,
                CancellationToken cancellationToken)
        {
            var query =
                from attempt in _context.PuzzleAttempts.AsNoTracking()
                join user in _context.Users.AsNoTracking()
                    on attempt.UserId equals (int?)user.Id
                where
                    user.Id == userId &&
                    attempt.PlayedOn >= startDate &&
                    attempt.PlayedOn <= endDate
                select new
                {
                    UserId = user.Id,
                    attempt.Score,
                    attempt.IsScoreDepleted,
                    attempt.CountryCode
                };

            if (country != null)
            {
                query = query.Where(x => x.CountryCode == country);
            }

            var userEntry = await query
                .GroupBy(x => x.UserId)
                .Select(group => new
                {
                    TotalScore = group.Sum(x => x.Score),
                    SolvedCount = group.Count(x => !x.IsScoreDepleted && x.Score > 0m)
                })
                .FirstOrDefaultAsync(cancellationToken);

            if (userEntry == null)
            {
                return null;
            }

            var allEntries =
                from attempt in _context.PuzzleAttempts.AsNoTracking()
                join user in _context.Users.AsNoTracking()
                    on attempt.UserId equals (int?)user.Id
                where
                    attempt.PlayedOn >= startDate &&
                    attempt.PlayedOn <= endDate
                select new
                {
                    UserId = user.Id,
                    attempt.Score,
                    attempt.IsScoreDepleted,
                    attempt.CountryCode
                };

            if (country != null)
            {
                allEntries = allEntries.Where(
                    x => x.CountryCode == country);
            }

            var groupedEntries = allEntries
                .GroupBy(x => x.UserId)
                .Select(group => new
                {
                    TotalScore = group.Sum(x => x.Score),
                    SolvedCount = group.Count(x => !x.IsScoreDepleted && x.Score > 0m)
                });

            int usersAhead = await groupedEntries.CountAsync(
                x => x.TotalScore > userEntry.TotalScore,
                cancellationToken);

            return await CreateEntryAsync(
                userId,
                userEntry.TotalScore,
                userEntry.SolvedCount,
                usersAhead + 1,
                cancellationToken);
        }

        private async Task<LeaderboardEntryDto?>
            GetCurrentUserFromDatabaseAsync(
                string period,
                string periodKey,
                string? country,
                int userId,
                CancellationToken cancellationToken)
        {
            string identity = $"user:{userId}";

            // Kullanıcının gerçekten Users tablosunda bulunmasını zorunlu tut.
            var query =
                from score in _context.LeaderboardScores.AsNoTracking()
                join user in _context.Users.AsNoTracking()
                    on score.UserId equals user.Id
                where
                    score.Period == period &&
                    score.PeriodKey == periodKey &&
                    score.CountryCode == country
                select new
                {
                    user.Id,
                    score.ClientId,
                    score.TotalScore,
                    score.SolvedCount
                };

            var userEntry = await query
                .Where(x => x.Id == userId && x.ClientId == identity)
                .Select(x => new
                {
                    x.TotalScore,
                    x.SolvedCount
                })
                .FirstOrDefaultAsync(cancellationToken);

            if (userEntry == null)
            {
                return null;
            }

            int usersAhead = await query.CountAsync(
                x => x.TotalScore > userEntry.TotalScore,
                cancellationToken);

            return await CreateEntryAsync(
                userId,
                userEntry.TotalScore,
                userEntry.SolvedCount,
                usersAhead + 1,
                cancellationToken);
        }

        private async Task<List<(string ClientId, decimal TotalScore, int SolvedCount)>>
            GetTopFromDatabaseAsync(
                string period,
                string periodKey,
                string? country,
                int limit,
                CancellationToken cancellationToken)
        {
            // LeaderboardScores kayıtlarını gerçek kullanıcılarla eşleştir.
            var entries = await (
                from score in _context.LeaderboardScores.AsNoTracking()
                join user in _context.Users.AsNoTracking()
                    on score.UserId equals user.Id
                where
                    score.Period == period &&
                    score.PeriodKey == periodKey &&
                    score.CountryCode == country
                orderby
                    score.TotalScore descending,
                    score.ClientId
                select new
                {
                    score.ClientId,
                    score.TotalScore,
                    score.SolvedCount
                })
                .Take(limit)
                .ToListAsync(cancellationToken);

            return entries
                .Select(x => (
                    x.ClientId,
                    x.TotalScore,
                    x.SolvedCount))
                .ToList();
        }

    }
}
