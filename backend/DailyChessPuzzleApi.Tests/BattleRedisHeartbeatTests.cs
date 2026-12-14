using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BattleRedisHeartbeatTests
{
    private static RedisBattleHeartbeatStore CreateStore(
        RedisTestDatabase redis)
    {
        return new RedisBattleHeartbeatStore(
            redis.Connection,
            Options.Create(new GameSessionSettings
            {
                KeyPrefix = redis.CreateKey("battle-heartbeat")
            }));
    }

    [RedisFact]
    public async Task Missing_heartbeat_is_disconnected()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);

        Assert.False(await store.IsConnectedAsync(
            Guid.NewGuid(), 1));
    }

    [RedisFact]
    public async Task Heartbeat_marks_player_connected()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var matchId = Guid.NewGuid();

        await store.TouchAsync(matchId, 1, "connection-a");

        Assert.True(await store.IsConnectedAsync(matchId, 1));
        Assert.False(await store.IsConnectedAsync(matchId, 2));
    }

    [RedisFact]
    public async Task Removing_last_connection_disconnects_player()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var matchId = Guid.NewGuid();

        await store.TouchAsync(matchId, 1, "connection-a");
        await store.RemoveAsync(matchId, 1, "connection-a");

        Assert.False(await store.IsConnectedAsync(matchId, 1));
    }

    [RedisFact]
    public async Task Multiple_connections_preserve_presence()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var matchId = Guid.NewGuid();

        await store.TouchAsync(matchId, 1, "connection-a");
        await store.TouchAsync(matchId, 1, "connection-b");

        await store.RemoveAsync(matchId, 1, "connection-a");

        Assert.True(await store.IsConnectedAsync(matchId, 1));

        await store.RemoveAsync(matchId, 1, "connection-b");

        Assert.False(await store.IsConnectedAsync(matchId, 1));
    }

    [RedisFact]
    public async Task Heartbeats_are_isolated_by_match()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);

        var first = Guid.NewGuid();
        var second = Guid.NewGuid();

        await store.TouchAsync(first, 1, "connection-a");

        Assert.True(await store.IsConnectedAsync(first, 1));
        Assert.False(await store.IsConnectedAsync(second, 1));
    }

    [RedisFact]
    public async Task Removing_unknown_connection_preserves_presence()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var matchId = Guid.NewGuid();

        await store.TouchAsync(matchId, 1, "connection-a");

        await store.RemoveAsync(
            matchId, 1, "unknown-connection");

        Assert.True(await store.IsConnectedAsync(matchId, 1));
    }
}