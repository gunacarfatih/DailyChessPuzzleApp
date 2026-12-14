using DailyChessPuzzleApi.Services.Rush;
using Microsoft.Extensions.Logging.Abstractions;
using StackExchange.Redis;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class RushLeaderboardCacheIntegrationTests
{
    [RedisFact]
    public async Task Generation_changes_after_invalidation()
    {
        var connection = Environment.GetEnvironmentVariable(
            "DCP_TEST_REDIS");

        if (string.IsNullOrWhiteSpace(connection))
            throw new InvalidOperationException(
                "Rush test Redis connection is required.");

        using var redis =
            await ConnectionMultiplexer.ConnectAsync(connection);

        var cache = new RushLeaderboardCache(
            redis,
            NullLogger<RushLeaderboardCache>.Instance);

        var duration = Random.Shared.Next(100000, 2000000000);
        var generationKey =
            RushLeaderboardCacheKeys.Generation(duration);

        try
        {
            var first = await cache.GetGenerationAsync(duration);

            Assert.NotNull(first);

            Assert.Equal(
                first,
                await cache.GetGenerationAsync(duration));

            await cache.InvalidateAsync(duration);

            var second =
                await cache.GetGenerationAsync(duration);

            Assert.NotNull(second);
            Assert.NotEqual(first, second);
        }
        finally
        {
            await redis.GetDatabase()
                .KeyDeleteAsync(generationKey);
        }
    }

    [RedisFact]
    public async Task Cache_snapshot_can_be_written_and_read()
    {
        var connection = Environment.GetEnvironmentVariable(
            "DCP_TEST_REDIS");

        if (string.IsNullOrWhiteSpace(connection))
            throw new InvalidOperationException(
                "Rush test Redis connection is required.");

        using var redis =
            await ConnectionMultiplexer.ConnectAsync(connection);

        var cache = new RushLeaderboardCache(
            redis,
            NullLogger<RushLeaderboardCache>.Instance);

        var key = $"rush-test:{Guid.NewGuid():N}";

        try
        {
            var expected = new[] { 10, 20, 30 };

            await cache.SetAsync(key, expected);

            var restored = await cache.GetAsync<int[]>(key);

            Assert.NotNull(restored);
            Assert.Equal(expected, restored);

            var ttl = await redis.GetDatabase()
                .KeyTimeToLiveAsync(key);

            Assert.NotNull(ttl);
            Assert.True(ttl.Value > TimeSpan.Zero);
            Assert.True(ttl.Value <= TimeSpan.FromSeconds(30));
        }
        finally
        {
            await redis.GetDatabase().KeyDeleteAsync(key);
        }
    }
}