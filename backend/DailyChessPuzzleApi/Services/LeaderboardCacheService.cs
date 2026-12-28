
using System.Globalization;
using DailyChessPuzzleApi.Services.Interfaces;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services
{
    public partial class LeaderboardCacheService : ILeaderboardCacheService
    {
        private readonly IDatabase _database;

        private const decimal ScoreScale = 10000m;

        private const decimal MaximumExactRedisInteger =
            9007199254740991m;

        public LeaderboardCacheService(IConnectionMultiplexer redis)
        {
            _database = redis.GetDatabase();
        }

        public async Task UpdateScoreAsync(
            string key,
            string clientId,
            decimal totalScore,
            int solvedCount,
            long revision)
        {
            await ExecuteScoreUpdateAsync(
                key,
                null,
                clientId,
                totalScore,
                solvedCount,
                revision);
        }

        public async Task UpdateDailyScoreAsync(
            string key,
            string versionKey,
            string clientId,
            decimal totalScore,
            int solvedCount,
            long revision)
        {
            await ExecuteScoreUpdateAsync(
                key,
                versionKey,
                clientId,
                totalScore,
                solvedCount,
                revision);
        }

        public Task RemoveScoreAsync(
            string key,
            string clientId,
            long revision)
        {
            return ExecuteScoreRemovalAsync(
                key,
                null,
                clientId,
                revision);
        }

        public Task RemoveDailyScoreAsync(
            string key,
            string versionKey,
            string clientId,
            long revision)
        {
            return ExecuteScoreRemovalAsync(
                key,
                versionKey,
                clientId,
                revision);
        }

        private async Task ExecuteScoreRemovalAsync(
            string key,
            string? versionKey,
            string clientId,
            long revision)
        {
            if (string.IsNullOrWhiteSpace(clientId) || clientId.Contains('\u001F'))
            {
                throw new ArgumentException(
                    "ClientId cannot be empty.",
                    nameof(clientId));
            }

            if (revision < 0)
            {
                throw new ArgumentOutOfRangeException(
                    nameof(revision));
            }

            string membersKey = GetMemberKey(key);
            string revisionsKey = GetRevisionKey(key);

            RedisKey[] keys;

            if (versionKey == null)
            {
                keys =
                [
                    key,
                    membersKey,
                    revisionsKey
                ];
            }
            else
            {
                keys =
                [
                    key,
                    membersKey,
                    revisionsKey,
                    versionKey
                ];
            }

            RedisValue[] values =
            [
                clientId,
                revision
            ];

            await _database.ScriptEvaluateAsync(
                RemoveScoreScript,
                keys,
                values);
        }

        private async Task ExecuteScoreUpdateAsync(
            string key,
            string? versionKey,
            string clientId,
            decimal totalScore,
            int solvedCount,
            long revision)
        {
            if (totalScore < 0m)
            {
                throw new ArgumentOutOfRangeException(
                    nameof(totalScore));
            }

            if (revision < 0)
            {
                throw new ArgumentOutOfRangeException(
                    nameof(revision));
            }

            string member = CreateMember(
                clientId,
                solvedCount);

            string membersKey = GetMemberKey(key);
            string revisionsKey = GetRevisionKey(key);

            RedisKey[] keys;

            if (versionKey == null)
            {
                keys =
                [
                    key,
                    membersKey,
                    revisionsKey
                ];
            }
            else
            {
                keys =
                [
                    key,
                    membersKey,
                    revisionsKey,
                    versionKey
                ];
            }

            RedisValue[] values =
            [
                clientId,
                member,
                EncodeScore(totalScore),
                revision
            ];

            await _database.ScriptEvaluateAsync(
                UpdateScoreScript,
                keys,
                values);
        }

        public async Task<bool> IsDailyCacheReadyAsync(
            string key)
        {
            return await _database.KeyExistsAsync(
                GetDailyReadyKey(key));
        }

        public async Task RebuildDailyAsync(
            string key,
            List<(
                string ClientId,
                decimal TotalScore,
                int SolvedCount,
                long Revision)> entries)
        {
            await ReplaceCacheAsync(
                key,
                entries,
                readyKey: GetDailyReadyKey(key));
        }

        public async Task<(decimal TotalScore, int SolvedCount)?>
            GetUserScoreAsync(
                string key,
                string clientId)
        {
            string membersKey = GetMemberKey(key);

            RedisValue member = await _database.HashGetAsync(
                membersKey,
                clientId);

            if (!member.HasValue)
            {
                return null;
            }

            double? score = await _database.SortedSetScoreAsync(
                key,
                member.ToString());

            if (!score.HasValue)
            {
                return null;
            }

            var decoded = DecodeMember(
                member.ToString());

            decimal totalScore = DecodeScore(score.Value);

            return (
                totalScore,
                decoded.SolvedCount);
        }

        public async Task<
            List<(
                string ClientId,
                decimal TotalScore,
                int SolvedCount)>>
            GetTopAsync(
                string key,
                int count,
                long offset = 0)
        {
            if (count <= 0)
            {
                return [];
            }

            if (offset < 0)
            {
                throw new ArgumentOutOfRangeException(
                    nameof(offset));
            }

            long end = checked(offset + count - 1L);

            var entries =
                await _database.SortedSetRangeByRankWithScoresAsync(
                    key,
                    offset,
                    end,
                    Order.Ascending);

            var result = new List<(
                string ClientId,
                decimal TotalScore,
                int SolvedCount)>();

            foreach (var entry in entries)
            {
                var decoded = DecodeMember(
                    entry.Element.ToString());

                decimal totalScore = DecodeScore(
                    entry.Score);

                result.Add((
                    decoded.ClientId,
                    totalScore,
                    decoded.SolvedCount));
            }

            return result;
        }

        // Standart yarışma sıralaması: 1, 2, 2, 4.
        // Eşit puanlı kullanıcılar aynı dereceyi alır.
        public async Task<long?> GetRankAsync(
            string key,
            string clientId)
        {
            const string rankScript = """
                local member = redis.call('HGET', KEYS[2], ARGV[1])
                if not member then return false end
                local score = redis.call('ZSCORE', KEYS[1], member)
                if not score then return false end
                return redis.call('ZCOUNT', KEYS[1], '-inf', '(' .. score) + 1
                """;

            RedisResult result = await _database.ScriptEvaluateAsync(
                rankScript,
                new RedisKey[] { key, GetMemberKey(key) },
                new RedisValue[] { clientId });

            return result.IsNull ? null : (long)result;
        }

        public async Task<bool> ExistsAsync(string key)
        {
            return await _database.KeyExistsAsync(key);
        }

        public async Task<long> GetVersionAsync(
            string versionKey)
        {
            RedisValue value =
                await _database.StringGetAsync(versionKey);

            if (!value.HasValue)
            {
                return 0;
            }

            return long.TryParse(
                value.ToString(),
                NumberStyles.Integer,
                CultureInfo.InvariantCulture,
                out long version)
                    ? version
                    : 0;
        }

        public Task<long> IncrementVersionAsync(
            string versionKey)
        {
            return _database.StringIncrementAsync(
                versionKey);
        }

    }
}
