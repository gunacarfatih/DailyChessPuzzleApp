using System.Text.Json;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Rush;

public sealed class RushLeaderboardCache(
    IConnectionMultiplexer redis,
    ILogger<RushLeaderboardCache> logger)
{
    private static readonly JsonSerializerOptions JsonOptions =
        new(JsonSerializerDefaults.Web);

    private static readonly TimeSpan SnapshotLifetime =
        TimeSpan.FromSeconds(30);

    private readonly IDatabase _database = redis.GetDatabase();

    public async Task<string?> GetGenerationAsync(
        int durationSeconds)
    {
        try
        {
            var key = RushLeaderboardCacheKeys.Generation(
                durationSeconds);

            var value = await _database.StringGetAsync(key);

            if (value.HasValue)
                return value.ToString();

            await _database.StringSetAsync(
                key,
                Guid.NewGuid().ToString("N"),
                when: When.NotExists);

            value = await _database.StringGetAsync(key);

            return value.HasValue ? value.ToString() : null;
        }
        catch (RedisException ex)
        {
            logger.LogWarning(ex,
                "Rush cache generation unavailable.");

            return null;
        }
    }

    public async Task<T?> GetAsync<T>(string key)
        where T : class
    {
        try
        {
            var value = await _database.StringGetAsync(key);

            return value.HasValue
                ? JsonSerializer.Deserialize<T>(
                    value.ToString(), JsonOptions)
                : null;
        }
        catch (Exception ex)
            when (ex is RedisException or JsonException)
        {
            logger.LogWarning(ex,
                "Rush leaderboard cache read failed.");

            return null;
        }
    }

    public async Task SetAsync<T>(string key, T value)
    {
        try
        {
            await _database.StringSetAsync(
                key,
                JsonSerializer.Serialize(value, JsonOptions),
                SnapshotLifetime);
        }
        catch (RedisException ex)
        {
            logger.LogWarning(ex,
                "Rush leaderboard cache write failed.");
        }
    }

    public async Task InvalidateAsync(int durationSeconds)
    {
        await _database.StringSetAsync(
            RushLeaderboardCacheKeys.Generation(
                durationSeconds),
            Guid.NewGuid().ToString("N"));
    }
}