using DailyChessPuzzleApi.Services.Messaging;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class MessagingRedisIntegrationTests
{
    private static RedisMessageTypingStore Store(
        RedisTestDatabase redis,
        int ttlSeconds = 5)
        => new(
            redis.Connection,
            Options.Create(new GameSessionSettings
            {
                KeyPrefix = redis.CreateKey(
                    $"messaging:{Guid.NewGuid():N}").ToString()
            }),
            Options.Create(new MessagingSettings
            {
                TypingIndicatorTtlSeconds = ttlSeconds
            }));

    [RedisFact]
    public async Task Missing_typing_key_returns_false()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = Store(redis);

        Assert.False(
            await store.GetAsync(Guid.NewGuid(), 1));
    }

    [RedisFact]
    public async Task Typing_can_be_started()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = Store(redis);
        var id = Guid.NewGuid();

        Assert.True(await store.SetAsync(id, 1, true));
        Assert.True(await store.GetAsync(id, 1));
    }

    [RedisFact]
    public async Task Repeated_typing_refreshes_without_new_transition()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = Store(redis);
        var id = Guid.NewGuid();

        Assert.True(await store.SetAsync(id, 1, true));
        Assert.False(await store.SetAsync(id, 1, true));
        Assert.True(await store.GetAsync(id, 1));
    }

    [RedisFact]
    public async Task Typing_can_be_stopped()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = Store(redis);
        var id = Guid.NewGuid();

        await store.SetAsync(id, 1, true);

        Assert.True(await store.SetAsync(id, 1, false));
        Assert.False(await store.GetAsync(id, 1));
    }

    [RedisFact]
    public async Task Stopping_missing_typing_is_idempotent()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = Store(redis);

        Assert.False(
            await store.SetAsync(Guid.NewGuid(), 1, false));
    }

    [RedisFact]
    public async Task Typing_is_isolated_between_users()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = Store(redis);
        var id = Guid.NewGuid();

        await store.SetAsync(id, 1, true);

        Assert.True(await store.GetAsync(id, 1));
        Assert.False(await store.GetAsync(id, 2));
    }

    [RedisFact]
    public async Task Typing_is_isolated_between_conversations()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = Store(redis);

        var first = Guid.NewGuid();
        var second = Guid.NewGuid();

        await store.SetAsync(first, 1, true);

        Assert.True(await store.GetAsync(first, 1));
        Assert.False(await store.GetAsync(second, 1));
    }

    [RedisFact]
    public async Task Typing_expires_automatically()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = Store(redis, ttlSeconds: 1);
        var id = Guid.NewGuid();

        await store.SetAsync(id, 1, true);

        using var timeout =
            new CancellationTokenSource(
                TimeSpan.FromSeconds(10));

        while (await store.GetAsync(id, 1))
        {
            await Task.Delay(100, timeout.Token);
        }

        Assert.False(await store.GetAsync(id, 1));
    }

    [RedisFact]
    public async Task Concurrent_typing_starts_have_one_transition()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = Store(redis);
        var id = Guid.NewGuid();

        var results = await Task.WhenAll(
            Enumerable.Range(0, 10)
                .Select(_ => store.SetAsync(id, 1, true)));

        Assert.Single(results, x => x);
    }
}