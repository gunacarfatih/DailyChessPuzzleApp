using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BattleRecoveryRedisTests
{
    private static RedisBattleSessionStore CreateStore(
        RedisTestDatabase redis)
    {
        return new RedisBattleSessionStore(
            redis.Connection,
            Options.Create(new GameSessionSettings
            {
                KeyPrefix = redis.CreateKey("battle-recovery")
            }));
    }

    private static BattleSession CreateSession()
    {
        var session = BattleTestSessions.Create();

        session.Id = Guid.NewGuid();
        session.CreatedAtUtc = DateTime.UtcNow;
        session.StartedAtUtc = session.CreatedAtUtc;
        session.DeadlineUtc = session.CreatedAtUtc
            .AddSeconds(session.DurationSeconds);

        return session;
    }

    [RedisFact]
    public async Task Discard_releases_both_players()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();

        Assert.Equal(
            BattleUpdateResult.Success,
            await store.CreateAsync(session));

        Assert.True(
            await store.TryDiscardStaleSessionAsync(session));

        Assert.Null(await store.GetAsync(session.Id));

        Assert.Null(await store.GetActiveAsync(
            session.PlayerA.UserId));

        Assert.Null(await store.GetActiveAsync(
            session.PlayerB.UserId));

        Assert.DoesNotContain(
            session.Id,
            await store.GetRecoverableAsync());
    }

    [RedisFact]
    public async Task Repeated_discard_is_idempotent()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();

        Assert.Equal(
            BattleUpdateResult.Success,
            await store.CreateAsync(session));

        Assert.True(
            await store.TryDiscardStaleSessionAsync(session));

        for (var i = 0; i < 5; i++)
        {
            Assert.False(
                await store.TryDiscardStaleSessionAsync(session));
        }
    }

    [RedisFact]
    public async Task Incorrect_version_preserves_session()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();

        Assert.Equal(
            BattleUpdateResult.Success,
            await store.CreateAsync(session));

        session.Version++;

        Assert.False(
            await store.TryDiscardStaleSessionAsync(session));

        Assert.NotNull(await store.GetAsync(session.Id));

        Assert.NotNull(await store.GetActiveAsync(
            session.PlayerA.UserId));

        Assert.NotNull(await store.GetActiveAsync(
            session.PlayerB.UserId));
    }

    [RedisFact]
    public async Task Incorrect_player_preserves_session()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();

        Assert.Equal(
            BattleUpdateResult.Success,
            await store.CreateAsync(session));

        var originalUserId = session.PlayerA.UserId;

        session.PlayerA.UserId = 99999;

        Assert.False(
            await store.TryDiscardStaleSessionAsync(session));

        Assert.NotNull(await store.GetAsync(session.Id));

        Assert.NotNull(await store.GetActiveAsync(
            originalUserId));
    }

    [RedisFact]
    public async Task Concurrent_discard_succeeds_only_once()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();

        Assert.Equal(
            BattleUpdateResult.Success,
            await store.CreateAsync(session));

        var results = await Task.WhenAll(
            Enumerable.Range(0, 10)
                .Select(_ =>
                    store.TryDiscardStaleSessionAsync(session)));

        Assert.Single(results, x => x);

        Assert.Null(await store.GetAsync(session.Id));

        Assert.DoesNotContain(
            session.Id,
            await store.GetRecoverableAsync());
    }

    [RedisFact]
    public async Task Old_discard_does_not_remove_new_match()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var oldSession = CreateSession();

        Assert.Equal(
            BattleUpdateResult.Success,
            await store.CreateAsync(oldSession));

        Assert.True(
            await store.TryDiscardStaleSessionAsync(oldSession));

        var newSession = CreateSession();

        Assert.Equal(
            BattleUpdateResult.Success,
            await store.CreateAsync(newSession));

        Assert.False(
            await store.TryDiscardStaleSessionAsync(oldSession));

        var activeA = await store.GetActiveAsync(
            newSession.PlayerA.UserId);

        var activeB = await store.GetActiveAsync(
            newSession.PlayerB.UserId);

        Assert.NotNull(activeA);
        Assert.NotNull(activeB);

        Assert.Equal(newSession.Id, activeA!.Id);
        Assert.Equal(newSession.Id, activeB!.Id);
    }
}