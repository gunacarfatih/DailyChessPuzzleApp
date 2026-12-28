
using System.Globalization;
using DailyChessPuzzleApi.Services.Interfaces;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services
{
    public partial class LeaderboardCacheService
    {
        // Birden fazla günlük leaderboard verisini birleştirir.
        // Her kullanıcı için en yüksek revision değeri korunur.
        // Puanlar decimal olarak toplanır.
        public async Task RebuildRangeAsync(
            string rangeKey,
            IReadOnlyCollection<string> dailyKeys,
            TimeSpan cacheDuration)
        {
            var aggregated = new Dictionary<
                string,
                (
                    decimal TotalScore,
                    int SolvedCount,
                    long Revision)>();

            foreach (string dailyKey in dailyKeys)
            {
                var dailyEntries =
                    await _database.SortedSetRangeByRankWithScoresAsync(
                        dailyKey,
                        0,
                        -1,
                        Order.Ascending);

                string dailyRevisionsKey =
                    GetRevisionKey(dailyKey);

                foreach (var entry in dailyEntries)
                {
                    var decoded = DecodeMember(
                        entry.Element.ToString());

                    decimal totalScore = DecodeScore(
                        entry.Score);

                    RedisValue revisionValue =
                        await _database.HashGetAsync(
                            dailyRevisionsKey,
                            decoded.ClientId);

                    long revision = 0;

                    if (revisionValue.HasValue)
                    {
                        long.TryParse(
                            revisionValue.ToString(),
                            NumberStyles.Integer,
                            CultureInfo.InvariantCulture,
                            out revision);
                    }

                    if (aggregated.TryGetValue(
                        decoded.ClientId,
                        out var existing))
                    {
                        aggregated[decoded.ClientId] = (
                            checked(
                                existing.TotalScore + totalScore),

                            checked(
                                existing.SolvedCount +
                                decoded.SolvedCount),

                            Math.Max(
                                existing.Revision,
                                revision));
                    }
                    else
                    {
                        aggregated[decoded.ClientId] = (
                            totalScore,
                            decoded.SolvedCount,
                            revision);
                    }
                }
            }

            var entries = aggregated
                .Select(x => (
                    ClientId: x.Key,
                    TotalScore: x.Value.TotalScore,
                    SolvedCount: x.Value.SolvedCount,
                    Revision: x.Value.Revision))
                .ToList();

            await ReplaceCacheAsync(
                rangeKey,
                entries,
                cacheDuration);
        }

        public async Task RebuildAsync(
            string key,
            List<(
                string ClientId,
                decimal TotalScore,
                int SolvedCount,
                long Revision)> entries)
        {
            await ReplaceCacheAsync(
                key,
                entries);
        }

        private async Task ReplaceCacheAsync(
            string key,
            List<(
                string ClientId,
                decimal TotalScore,
                int SolvedCount,
                long Revision)> entries,
            TimeSpan? cacheDuration = null,
            string? readyKey = null)
        {
            string membersKey = GetMemberKey(key);
            string revisionsKey = GetRevisionKey(key);

            string suffix = Guid.NewGuid().ToString("N");

            string tempKey =
                $"{key}:rebuild:{suffix}";

            string tempMembersKey =
                $"{membersKey}:rebuild:{suffix}";

            string tempRevisionsKey =
                $"{revisionsKey}:rebuild:{suffix}";

            try
            {
                if (entries.Count > 0)
                {
                    var sortedSetEntries =
                        new SortedSetEntry[entries.Count];

                    var hashEntries =
                        new HashEntry[entries.Count];

                    var revisionEntries =
                        new HashEntry[entries.Count];

                    for (int i = 0; i < entries.Count; i++)
                    {
                        var entry = entries[i];

                        if (entry.TotalScore < 0m)
                        {
                            throw new ArgumentOutOfRangeException(
                                nameof(entries),
                                "TotalScore cannot be negative.");
                        }

                        if (entry.Revision < 0)
                        {
                            throw new ArgumentOutOfRangeException(
                                nameof(entries),
                                "Revision cannot be negative.");
                        }

                        string member = CreateMember(
                            entry.ClientId,
                            entry.SolvedCount);

                        sortedSetEntries[i] =
                            new SortedSetEntry(
                                member,
                                EncodeScore(entry.TotalScore));

                        hashEntries[i] =
                            new HashEntry(
                                entry.ClientId,
                                member);

                        revisionEntries[i] =
                            new HashEntry(
                                entry.ClientId,
                                entry.Revision);
                    }

                    await _database.SortedSetAddAsync(
                        tempKey,
                        sortedSetEntries);

                    await _database.HashSetAsync(
                        tempMembersKey,
                        hashEntries);

                    await _database.HashSetAsync(
                        tempRevisionsKey,
                        revisionEntries);
                }

                long ttlSeconds = 0;

                if (cacheDuration.HasValue)
                {
                    if (cacheDuration.Value <= TimeSpan.Zero)
                    {
                        throw new ArgumentOutOfRangeException(
                            nameof(cacheDuration),
                            "Cache duration must be greater than zero.");
                    }

                    ttlSeconds = checked(
                        (long)Math.Ceiling(
                            cacheDuration.Value.TotalSeconds));
                }

                RedisKey[] keys =
                [
                    key,
                    membersKey,
                    revisionsKey,
                    tempKey,
                    tempMembersKey,
                    tempRevisionsKey
                ];

                if (readyKey != null)
                {
                    keys =
                    [
                        key,
                        membersKey,
                        revisionsKey,
                        tempKey,
                        tempMembersKey,
                        tempRevisionsKey,
                        readyKey
                    ];
                }

                RedisValue[] values =
                [
                    ttlSeconds
                ];

                await _database.ScriptEvaluateAsync(
                    ReplaceCacheScript,
                    keys,
                    values);
            }
            catch
            {
                await _database.KeyDeleteAsync(tempKey);

                await _database.KeyDeleteAsync(
                    tempMembersKey);

                await _database.KeyDeleteAsync(
                    tempRevisionsKey);

                throw;
            }
        }

    }
}
