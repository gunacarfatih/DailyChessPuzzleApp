using DailyChessPuzzleApi.Models.Social;
using DailyChessPuzzleApi.Services.Social;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class SocialPresenceRedisIntegrationTests
{
    private static RedisSocialPresenceStore CreateStore(
        RedisTestDatabase redis,
        string prefix,
        int ttlSeconds = 90)
    {
        return new RedisSocialPresenceStore(
            redis.Connection,
            Options.Create(new GameSessionSettings
            {
                KeyPrefix = prefix
            }),
            Options.Create(new SocialSettings
            {
                PresenceTtlSeconds = ttlSeconds,
                PresenceHeartbeatSeconds = 30
            }));
    }

    private static string CreatePrefix(RedisTestDatabase redis)
        => redis.CreateKey($"social:{Guid.NewGuid():N}").ToString();

    [RedisFact]
    public async Task Unknown_user_is_offline()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis, CreatePrefix(redis));

        var result = await store.GetAsync(1);

        Assert.Equal(
            SocialPresenceStatus.Offline,
            result.Status);

        Assert.Null(result.LastSeenAtUtc);
    }

    [RedisFact]
    public async Task Heartbeat_marks_user_online()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis, CreatePrefix(redis));

        await store.HeartbeatAsync(1, "connection-a");

        var result = await store.GetAsync(1);

        Assert.Equal(
            SocialPresenceStatus.Online,
            result.Status);
    }

    [RedisFact]
    public async Task Disconnect_marks_user_offline()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis, CreatePrefix(redis));

        await store.HeartbeatAsync(1, "connection-a");
        await store.DisconnectAsync(1, "connection-a");

        var result = await store.GetAsync(1);

        Assert.Equal(
            SocialPresenceStatus.Offline,
            result.Status);

        Assert.NotNull(result.LastSeenAtUtc);
    }

    [RedisFact]
    public async Task Multiple_connections_keep_user_online()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis, CreatePrefix(redis));

        await store.HeartbeatAsync(1, "mobile");
        await store.HeartbeatAsync(1, "web");

        await store.DisconnectAsync(1, "mobile");

        Assert.Equal(
            SocialPresenceStatus.Online,
            (await store.GetAsync(1)).Status);

        await store.DisconnectAsync(1, "web");

        Assert.Equal(
            SocialPresenceStatus.Offline,
            (await store.GetAsync(1)).Status);
    }

    [RedisFact]
    public async Task Active_connection_can_enter_game()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis, CreatePrefix(redis));

        await store.HeartbeatAsync(1, "mobile");
        await store.SetInGameAsync(1, "mobile", true);

        Assert.Equal(
            SocialPresenceStatus.InGame,
            (await store.GetAsync(1)).Status);
    }

    [RedisFact]
    public async Task Leaving_game_restores_online_status()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis, CreatePrefix(redis));

        await store.HeartbeatAsync(1, "mobile");
        await store.SetInGameAsync(1, "mobile", true);
        await store.SetInGameAsync(1, "mobile", false);

        Assert.Equal(
            SocialPresenceStatus.Online,
            (await store.GetAsync(1)).Status);
    }

    [RedisFact]
    public async Task Unknown_connection_cannot_enter_game()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis, CreatePrefix(redis));

        await store.SetInGameAsync(1, "unknown", true);

        Assert.Equal(
            SocialPresenceStatus.Offline,
            (await store.GetAsync(1)).Status);
    }

    [RedisFact]
    public async Task Heartbeat_preserves_in_game_status()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis, CreatePrefix(redis));

        await store.HeartbeatAsync(1, "mobile");
        await store.SetInGameAsync(1, "mobile", true);
        await store.HeartbeatAsync(1, "mobile");

        Assert.Equal(
            SocialPresenceStatus.InGame,
            (await store.GetAsync(1)).Status);
    }

    [RedisFact]
    public async Task Disconnect_removes_game_status()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis, CreatePrefix(redis));

        await store.HeartbeatAsync(1, "mobile");
        await store.HeartbeatAsync(1, "web");

        await store.SetInGameAsync(1, "mobile", true);
        await store.DisconnectAsync(1, "mobile");

        Assert.Equal(
            SocialPresenceStatus.Online,
            (await store.GetAsync(1)).Status);
    }

    [RedisFact]
    public async Task Other_game_connection_preserves_in_game_status()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis, CreatePrefix(redis));

        await store.HeartbeatAsync(1, "mobile");
        await store.HeartbeatAsync(1, "web");

        await store.SetInGameAsync(1, "mobile", true);
        await store.SetInGameAsync(1, "web", true);

        await store.SetInGameAsync(1, "mobile", false);

        Assert.Equal(
            SocialPresenceStatus.InGame,
            (await store.GetAsync(1)).Status);
    }

    [RedisFact]
    public async Task Different_users_are_isolated()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis, CreatePrefix(redis));

        await store.HeartbeatAsync(1, "mobile");

        Assert.Equal(
            SocialPresenceStatus.Online,
            (await store.GetAsync(1)).Status);

        Assert.Equal(
            SocialPresenceStatus.Offline,
            (await store.GetAsync(2)).Status);
    }

    [RedisFact]
    public async Task Different_prefixes_are_isolated()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var first = CreateStore(redis, CreatePrefix(redis));
        var second = CreateStore(redis, CreatePrefix(redis));

        await first.HeartbeatAsync(1, "mobile");

        Assert.Equal(
            SocialPresenceStatus.Online,
            (await first.GetAsync(1)).Status);

        Assert.Equal(
            SocialPresenceStatus.Offline,
            (await second.GetAsync(1)).Status);
    }

    [RedisFact]
    public async Task Store_instances_share_presence_state()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var prefix = CreatePrefix(redis);

        var first = CreateStore(redis, prefix);
        var second = CreateStore(redis, prefix);

        await first.HeartbeatAsync(1, "mobile");

        Assert.Equal(
            SocialPresenceStatus.Online,
            (await second.GetAsync(1)).Status);

        await second.DisconnectAsync(1, "mobile");

        Assert.Equal(
            SocialPresenceStatus.Offline,
            (await first.GetAsync(1)).Status);
    }

    [RedisFact]
    public async Task Concurrent_heartbeats_preserve_connections()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis, CreatePrefix(redis));

        var connections = Enumerable.Range(1, 10)
            .Select(x => $"connection-{x}")
            .ToArray();

        await Task.WhenAll(
            connections.Select(
                x => store.HeartbeatAsync(1, x)));

        await Task.WhenAll(
            connections.Skip(1).Select(
                x => store.DisconnectAsync(1, x)));

        Assert.Equal(
            SocialPresenceStatus.Online,
            (await store.GetAsync(1)).Status);

        await store.DisconnectAsync(1, connections[0]);

        Assert.Equal(
            SocialPresenceStatus.Offline,
            (await store.GetAsync(1)).Status);
    }

    [RedisFact]
    public async Task Duplicate_heartbeat_does_not_duplicate_connection()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis, CreatePrefix(redis));

        await Task.WhenAll(
            Enumerable.Range(0, 10)
                .Select(_ =>
                    store.HeartbeatAsync(1, "mobile")));

        await store.DisconnectAsync(1, "mobile");

        Assert.Equal(
            SocialPresenceStatus.Offline,
            (await store.GetAsync(1)).Status);
    }

    [RedisFact]
    public async Task Duplicate_disconnect_is_safe()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis, CreatePrefix(redis));

        await store.HeartbeatAsync(1, "mobile");

        await store.DisconnectAsync(1, "mobile");
        await store.DisconnectAsync(1, "mobile");

        Assert.Equal(
            SocialPresenceStatus.Offline,
            (await store.GetAsync(1)).Status);
    }

    [RedisFact]
    public async Task Expired_connection_becomes_offline()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(
            redis, CreatePrefix(redis), ttlSeconds: 1);

        await store.HeartbeatAsync(1, "mobile");

        var deadline = DateTime.UtcNow.AddSeconds(10);

        while (DateTime.UtcNow < deadline)
        {
            if ((await store.GetAsync(1)).Status ==
                SocialPresenceStatus.Offline)
            {
                break;
            }

            await Task.Delay(100);
        }

        Assert.Equal(
            SocialPresenceStatus.Offline,
            (await store.GetAsync(1)).Status);
    }

    [RedisFact]
    public async Task Expired_game_connection_is_removed()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(
            redis, CreatePrefix(redis), ttlSeconds: 1);

        await store.HeartbeatAsync(1, "mobile");
        await store.SetInGameAsync(1, "mobile", true);

        var deadline = DateTime.UtcNow.AddSeconds(10);

        while (DateTime.UtcNow < deadline)
        {
            if ((await store.GetAsync(1)).Status ==
                SocialPresenceStatus.Offline)
            {
                break;
            }

            await Task.Delay(100);
        }

        await store.HeartbeatAsync(1, "web");

        Assert.Equal(
            SocialPresenceStatus.Online,
            (await store.GetAsync(1)).Status);
    }
}