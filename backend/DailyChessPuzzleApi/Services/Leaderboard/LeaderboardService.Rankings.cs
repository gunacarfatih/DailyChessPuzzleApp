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
        private async Task<List<LeaderboardEntryDto>> CreateRankingsAsync(
            List<(string ClientId, decimal TotalScore, int SolvedCount)> entries,
            CancellationToken cancellationToken)
        {
            var userIds = entries
                .Select(x => ParseUserId(x.ClientId))
                .Where(x => x.HasValue)
                .Select(x => x!.Value)
                .Distinct()
                .ToList();

            // Kullanıcı adlarını tek sorguda getirerek N+1 sorgu problemini önle.
            var usernames = await _context.Users
                .AsNoTracking()
                .Where(x => userIds.Contains(x.Id))
                .Select(x => new
                {
                    x.Id,
                    x.Username
                })
                .ToDictionaryAsync(
                    x => x.Id,
                    x => x.Username,
                    cancellationToken);

            var rankings = new List<LeaderboardEntryDto>();

            int currentRank = 0;
            int visiblePosition = 0;

            decimal previousScore = -1;

            foreach (var entry in entries)
            {
                int? userId = ParseUserId(entry.ClientId);

                // Geçersiz veya artık kayıtlı olmayan kullanıcıları gösterme.
                if (!userId.HasValue ||
                    !usernames.TryGetValue(userId.Value, out var username))
                {
                    continue;
                }

                visiblePosition++;

                // Eşit puana sahip kullanıcılar aynı sırayı alır.
                if (visiblePosition == 1 ||
                    entry.TotalScore != previousScore)
                {
                    currentRank = visiblePosition;
                }

                rankings.Add(new LeaderboardEntryDto
                {
                    Rank = currentRank,
                    PublicId = _publicIdService.Generate(userId.Value),
                    Username = username,
                    TotalScore = entry.TotalScore,
                    SolvedCount = entry.SolvedCount
                });

                previousScore = entry.TotalScore;
            }

            return rankings;
        }

        private async Task<LeaderboardEntryDto?> CreateEntryAsync(
            int userId,
            decimal totalScore,
            int solvedCount,
            int rank,
            CancellationToken cancellationToken)
        {
            var user = await _context.Users
                .AsNoTracking()
                .Where(x => x.Id == userId)
                .Select(x => new
                {
                    x.Id,
                    x.Username
                })
                .FirstOrDefaultAsync(cancellationToken);

            if (user == null)
            {
                return null;
            }

            return new LeaderboardEntryDto
            {
                Rank = rank,
                PublicId = _publicIdService.Generate(user.Id),
                Username = user.Username,
                TotalScore = totalScore,
                SolvedCount = solvedCount
            };
        }

    }
}
