using DailyChessPuzzleApi.Models.Practice;
using DailyChessPuzzleApi.Services.Practice;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class PracticeRedisSessionStoreTests
{
    private static RedisPracticeSessionStore CreateStore(
        RedisTestDatabase redis)
        => new(
            redis.Connection,
            Options.Create(new GameSessionSettings
            {
                KeyPrefix = redis.CreateKey("practice")
            }),
            Options.Create(new PracticeSettings()));

    private static PracticeSession CreateSession(
        int? userId = null,
        string clientId = "guest-test")
    {
        var now = DateTime.UtcNow;

        return new PracticeSession
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            ClientId = userId.HasValue ? null : clientId,
            CurrentPuzzleId = 1,
            CurrentMoveIndex = 1,
            UsedPuzzleIds = [1],
            StartedAtUtc = now,
            PuzzleStartedAtUtc = now,
            LastActivityAtUtc = now,
            Status = PracticeSessionStatus.Active
        };
    }

    private static PracticeOperationRecord Operation(
        long version = 1,
        string fingerprint = "test-fingerprint",
        Guid? id = null)
        => new(
            id ?? Guid.NewGuid(),
            fingerprint,
            version,
            "{}");

    [RedisFact]
    public async Task Session_can_be_created_and_loaded()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession(42);

        Assert.True(await store.CreateAsync(session));

        var loaded = Assert.IsType<PracticeSession>(
            await store.GetAsync(session.Id));

        Assert.Equal(session.Id, loaded.Id);
        Assert.Equal(42, loaded.UserId);
        Assert.Equal(0L, loaded.Version);
        Assert.Equal(1, loaded.CurrentPuzzleId);
        Assert.Equal(
            PracticeSessionStatus.Active, loaded.Status);
    }

    [RedisFact]
    public async Task Missing_session_returns_null()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);

        Assert.Null(
            await store.GetAsync(Guid.NewGuid()));
    }

    [RedisFact]
    public async Task Owner_cannot_create_two_active_sessions()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);

        Assert.True(
            await store.CreateAsync(CreateSession(42)));

        Assert.False(
            await store.CreateAsync(CreateSession(42)));
    }

    [RedisFact]
    public async Task Different_users_can_create_sessions()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);

        Assert.True(
            await store.CreateAsync(CreateSession(42)));

        Assert.True(
            await store.CreateAsync(CreateSession(43)));
    }

    [RedisFact]
    public async Task Different_guests_can_create_sessions()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);

        Assert.True(await store.CreateAsync(
            CreateSession(clientId: "guest-a")));

        Assert.True(await store.CreateAsync(
            CreateSession(clientId: "guest-b")));
    }

    [RedisFact]
    public async Task Active_session_can_be_found_by_owner()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession(42);

        Assert.True(await store.CreateAsync(session));

        var active = Assert.IsType<PracticeSession>(
            await store.GetActiveAsync(42, null));

        Assert.Equal(session.Id, active.Id);
        Assert.Null(await store.GetActiveAsync(43, null));
    }

    [RedisFact]
    public async Task Guest_session_is_isolated_from_other_guests()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession(clientId: "guest-a");

        Assert.True(await store.CreateAsync(session));

        Assert.NotNull(
            await store.GetActiveAsync(null, "guest-a"));

        Assert.Null(
            await store.GetActiveAsync(null, "guest-b"));
    }

    [RedisFact]
    public async Task Successful_update_increments_version()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();

        Assert.True(await store.CreateAsync(session));

        session.CurrentWrongMoves = 1;
        session.TotalWrongMoves = 1;

        var result = await store.TryUpdateAsync(
            session, 0, Operation());

        Assert.Equal(
            PracticeUpdateResult.Success, result.Result);

        var loaded = Assert.IsType<PracticeSession>(
            await store.GetAsync(session.Id));

        Assert.Equal(1L, loaded.Version);
        Assert.Equal(1, loaded.CurrentWrongMoves);
        Assert.Equal(1L, loaded.TotalWrongMoves);
    }

    [RedisFact]
    public async Task Concurrent_updates_only_apply_one_version()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();

        Assert.True(await store.CreateAsync(session));

        var first = Assert.IsType<PracticeSession>(
            await store.GetAsync(session.Id));

        var second = Assert.IsType<PracticeSession>(
            await store.GetAsync(session.Id));

        first.CurrentWrongMoves = 1;
        first.TotalWrongMoves = 1;

        second.CurrentWrongMoves = 1;
        second.TotalWrongMoves = 1;

        var results = await Task.WhenAll(
            store.TryUpdateAsync(first, 0, Operation()),
            store.TryUpdateAsync(second, 0, Operation()));

        Assert.Single(results, x =>
            x.Result == PracticeUpdateResult.Success);

        Assert.Single(results, x =>
            x.Result == PracticeUpdateResult.VersionConflict);

        var loaded = Assert.IsType<PracticeSession>(
            await store.GetAsync(session.Id));

        Assert.Equal(1L, loaded.Version);
        Assert.Equal(1L, loaded.TotalWrongMoves);
    }

    [RedisFact]
    public async Task Operation_can_be_retrieved_after_update()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();
        var operation = Operation();

        Assert.True(await store.CreateAsync(session));

        Assert.Equal(
            PracticeUpdateResult.Success,
            (await store.TryUpdateAsync(
                session, 0, operation)).Result);

        var stored = Assert.IsType<PracticeOperationRecord>(
            await store.GetOperationAsync(
                session.Id, operation.OperationId));

        Assert.Equal(operation.Fingerprint, stored.Fingerprint);
        Assert.Equal(operation.ResponseJson, stored.ResponseJson);
        Assert.Equal(1L, stored.AppliedVersion);
    }

    [RedisFact]
    public async Task Replayed_operation_is_not_applied_twice()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();
        var operation = Operation();

        Assert.True(await store.CreateAsync(session));

        var duplicate = Assert.IsType<PracticeSession>(
            await store.GetAsync(session.Id));

        session.CurrentWrongMoves = 1;
        session.TotalWrongMoves = 1;

        duplicate.CurrentWrongMoves = 1;
        duplicate.TotalWrongMoves = 1;

        Assert.Equal(
            PracticeUpdateResult.Success,
            (await store.TryUpdateAsync(
                session, 0, operation)).Result);

        Assert.Equal(
            PracticeUpdateResult.AlreadyProcessed,
            (await store.TryUpdateAsync(
                duplicate, 0, operation)).Result);

        var loaded = Assert.IsType<PracticeSession>(
            await store.GetAsync(session.Id));

        Assert.Equal(1L, loaded.TotalWrongMoves);
        Assert.Equal(1L, loaded.Version);
    }

    [RedisFact]
    public async Task Same_operation_id_with_different_payload_conflicts()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();
        var operation = Operation();

        Assert.True(await store.CreateAsync(session));

        var duplicate = Assert.IsType<PracticeSession>(
            await store.GetAsync(session.Id));

        Assert.Equal(
            PracticeUpdateResult.Success,
            (await store.TryUpdateAsync(
                session, 0, operation)).Result);

        var conflicting = Operation(
            fingerprint: "different-fingerprint",
            id: operation.OperationId);

        Assert.Equal(
            PracticeUpdateResult.OperationConflict,
            (await store.TryUpdateAsync(
                duplicate, 0, conflicting)).Result);
    }

    [RedisFact]
    public async Task Completed_session_releases_owner()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession(42);

        Assert.True(await store.CreateAsync(session));

        session.Status = PracticeSessionStatus.Completed;
        session.CompletedAtUtc = DateTime.UtcNow;

        Assert.Equal(
            PracticeUpdateResult.Success,
            (await store.TryUpdateAsync(
                session, 0, Operation())).Result);

        Assert.Null(
            await store.GetActiveAsync(42, null));

        Assert.True(
            await store.CreateAsync(CreateSession(42)));
    }

    [RedisFact]
    public async Task Completed_session_cannot_be_reactivated()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();

        Assert.True(await store.CreateAsync(session));

        session.Status = PracticeSessionStatus.Completed;
        session.CompletedAtUtc = DateTime.UtcNow;

        Assert.Equal(
            PracticeUpdateResult.Success,
            (await store.TryUpdateAsync(
                session, 0, Operation())).Result);

        var loaded = Assert.IsType<PracticeSession>(
            await store.GetAsync(session.Id));

        loaded.Status = PracticeSessionStatus.Active;
        loaded.CompletedAtUtc = null;

        Assert.Equal(
            PracticeUpdateResult.InvalidStatus,
            (await store.TryUpdateAsync(
                loaded, 1, Operation(version: 2))).Result);
    }
}