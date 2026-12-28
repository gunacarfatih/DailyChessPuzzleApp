
using System.Globalization;
using DailyChessPuzzleApi.Services.Interfaces;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services
{
    public partial class LeaderboardCacheService
    {
        // Decimal puanı Redis'in güvenli tam sayı aralığına
        // ölçeklendirir.
        //
        // Örnek:
        // 835.0385 -> -8350385
        private static double EncodeScore(decimal totalScore)
        {
            if (totalScore < 0m)
            {
                throw new ArgumentOutOfRangeException(
                    nameof(totalScore));
            }

            if (totalScore >
                MaximumExactRedisInteger / ScoreScale)
            {
                throw new ArgumentOutOfRangeException(
                    nameof(totalScore),
                    "Score exceeds Redis exact integer capacity.");
            }

            decimal scaledScore =
                totalScore * ScoreScale;

            if (scaledScore != decimal.Truncate(scaledScore))
            {
                throw new ArgumentException(
                    "Score cannot contain more than four decimal places.",
                    nameof(totalScore));
            }

            long exactScore = checked(
                (long)scaledScore);

            return -(double)exactScore;
        }

        // Redis'teki ölçeklendirilmiş puanı gerçek
        // decimal puana dönüştürür.
        //
        // Örnek:
        // -8350385 -> 835.0385
        private static decimal DecodeScore(double redisScore)
        {
            if (!double.IsFinite(redisScore) ||
                redisScore > 0d ||
                redisScore < -(double)MaximumExactRedisInteger ||
                redisScore != Math.Truncate(redisScore))
            {
                throw new FormatException(
                    "Invalid scaled leaderboard Redis score.");
            }

            long scaledScore = checked(
                (long)(-redisScore));

            return scaledScore / ScoreScale;
        }

        private static string CreateMember(
            string clientId,
            int solvedCount)
        {
            if (string.IsNullOrWhiteSpace(clientId) || clientId.Contains('\u001F'))
            {
                throw new ArgumentException(
                    "ClientId cannot be empty.",
                    nameof(clientId));
            }

            if (solvedCount < 0)
            {
                throw new ArgumentOutOfRangeException(
                    nameof(solvedCount));
            }

            return $"{clientId}\u001F{solvedCount.ToString(CultureInfo.InvariantCulture)}";
        }

        private static (string ClientId, int SolvedCount) DecodeMember(string member)
        {
            int separatorIndex = member.LastIndexOf('\u001F');
            if (separatorIndex <= 0 ||
                !int.TryParse(member[(separatorIndex + 1)..],
                    NumberStyles.None, CultureInfo.InvariantCulture, out int solvedCount))
            {
                throw new FormatException("Invalid leaderboard Redis member format.");
            }

            return (member[..separatorIndex], solvedCount);
        }

        private static string GetMemberKey(string key)
        {
            return $"{key}:members";
        }

        private static string GetRevisionKey(string key)
        {
            return $"{key}:revisions";
        }

        private static string GetDailyReadyKey(string key)
        {
            return $"{key}:ready";
        }
    }
}
