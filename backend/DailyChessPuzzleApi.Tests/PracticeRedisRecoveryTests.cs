using DailyChessPuzzleApi.Models.Practice;
using DailyChessPuzzleApi.Services.Practice;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class PracticeRedisRecoveryTests
{
    private static (
        RedisPracticeSessionStore Store,
        RedisPracticeAttemptRecovery Recovery,
        string Prefix)
        CreateServices(RedisTestDatabase redis)
    {
        var prefix = redis.CreateKey("practice-recovery");

        var game = Options.Create(
            new GameSessionSettings
            {
                KeyPrefix = prefix
            });

        var practice = Options.Create(
            new PracticeSettings
            {
                SessionIdleTtlHours = 168,
                CompletedSessionTtlHours = 24
            });

        return (
            new RedisPracticeSessionStore(
                redis.Connection, game, practice),
            new RedisPracticeAttemptRecovery(
                redis.Connection, game, practice),
            prefix);
    }

    private static PracticeSession CreateSession()
    {
        var now = DateTime.UtcNow;

        return new PracticeSession
        {
            Id = Guid.NewGuid(),
            UserId = 42,
            CurrentPuzzleId = 1,
            CurrentMoveIndex = 1,
            UsedPuzzleIds = [1],
            StartedAtUtc = now,
            PuzzleStartedAtUtc = now,
            LastActivityAtUtc = now
        };
    }

    private static PracticeAttempt CompletePuzzle(
        PracticeSession session)
    {
        var attempt = new PracticeAttempt
        {
            Id = Guid.NewGuid(),
            SessionId = session.Id,
            UserId = session.UserId!.Value,
            PuzzleId = session.CurrentPuzzleId,
            Rating = 1400,
            Themes = "fork",
            Outcome = PracticePuzzleOutcome.Solved,
            CorrectMoves = 1,
            StartedAtUtc = session.PuzzleStartedAtUtc,
            CompletedAtUtc = DateTime.UtcNow,
            DurationMilliseconds = 1000
        };

        session.CurrentOutcome =
            PracticePuzzleOutcome.Solved;

        session.SolvedCount++;
        session.PerfectCount++;
        session.CurrentCorrectMoves++;
        session.TotalCorrectMoves++;

        session.PendingAttempts.Add(attempt);

        return attempt;
    }

    private static PracticeOperationRecord Operation(
        long version = 1)
        => new(
            Guid.NewGuid(),
            Guid.NewGuid().ToString("N"),
            version,
            "{}");

    [RedisFact]
    public async Task Active_session_has_idle_ttl()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var (store, _, prefix) = CreateServices(redis);
        var session = CreateSession();

        Assert.True(await store.CreateAsync(session));

        var ttl = await redis.Database.KeyTimeToLiveAsync(
            PracticeRedisKeys.Session(prefix, session.Id));

        Assert.NotNull(ttl);

        Assert.InRange(
            ttl.Value,
            TimeSpan.FromHours(167),
            TimeSpan.FromHours(168));
    }

    [RedisFact]
    public async Task Pending_attempt_prevents_session_expiry()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var (store, _, prefix) = CreateServices(redis);
        var session = CreateSession();

        Assert.True(await store.CreateAsync(session));

        CompletePuzzle(session);

        Assert.Equal(
            PracticeUpdateResult.Success,
            (await store.TryUpdateAsync(
                session, 0, Operation())).Result);

        var key = PracticeRedisKeys.Session(
            prefix, session.Id);

        Assert.True(
            await redis.Database.KeyExistsAsync(key));

        Assert.Null(
            await redis.Database.KeyTimeToLiveAsync(key));
    }

    [RedisFact]
    public async Task Pending_attempt_is_discoverable()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var (store, recovery, _) = CreateServices(redis);
        var session = CreateSession();

        Assert.True(await store.CreateAsync(session));

        var attempt = CompletePuzzle(session);

        Assert.Equal(
            PracticeUpdateResult.Success,
            (await store.TryUpdateAsync(
                session, 0, Operation())).Result);

        var pending = new List<PracticeSession>();

        await foreach (var item in recovery.GetPendingAsync())
            pending.Add(item);

        var restored = Assert.Single(pending);

        Assert.Equal(session.Id, restored.Id);

        Assert.Equal(
            attempt.Id,
            Assert.Single(restored.PendingAttempts).Id);
    }

    [RedisFact]
    public async Task Acknowledgement_restores_idle_ttl()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var (store, recovery, prefix) =
            CreateServices(redis);

        var session = CreateSession();

        Assert.True(await store.CreateAsync(session));

        var attempt = CompletePuzzle(session);

        Assert.Equal(
            PracticeUpdateResult.Success,
            (await store.TryUpdateAsync(
                session, 0, Operation())).Result);

        await recovery.AcknowledgeAsync(
            session.Id, [attempt.Id]);

        var loaded = Assert.IsType<PracticeSession>(
            await store.GetAsync(session.Id));

        Assert.Empty(loaded.PendingAttempts);
        Assert.Equal(1L, loaded.Version);

        var ttl = await redis.Database.KeyTimeToLiveAsync(
            PracticeRedisKeys.Session(prefix, session.Id));

        Assert.NotNull(ttl);

        Assert.InRange(
            ttl.Value,
            TimeSpan.FromHours(167),
            TimeSpan.FromHours(168));
    }

    [RedisFact]
    public async Task Acknowledgement_is_idempotent()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var (store, recovery, _) = CreateServices(redis);
        var session = CreateSession();

        Assert.True(await store.CreateAsync(session));

        var attempt = CompletePuzzle(session);

        Assert.Equal(
            PracticeUpdateResult.Success,
            (await store.TryUpdateAsync(
                session, 0, Operation())).Result);

        await recovery.AcknowledgeAsync(
            session.Id, [attempt.Id]);

        await recovery.AcknowledgeAsync(
            session.Id, [attempt.Id]);

        var loaded = Assert.IsType<PracticeSession>(
            await store.GetAsync(session.Id));

        Assert.Empty(loaded.PendingAttempts);
        Assert.Equal(1L, loaded.Version);
        Assert.Equal(1, loaded.SolvedCount);
    }

    [RedisFact]
    public async Task Unknown_acknowledgement_preserves_pending_attempt()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var (store, recovery, _) = CreateServices(redis);
        var session = CreateSession();

        Assert.True(await store.CreateAsync(session));

        var attempt = CompletePuzzle(session);

        Assert.Equal(
            PracticeUpdateResult.Success,
            (await store.TryUpdateAsync(
                session, 0, Operation())).Result);

        await recovery.AcknowledgeAsync(
            session.Id, [Guid.NewGuid()]);

        var loaded = Assert.IsType<PracticeSession>(
            await store.GetAsync(session.Id));

        Assert.Equal(
            attempt.Id,
            Assert.Single(loaded.PendingAttempts).Id);
    }

    [RedisFact]
    public async Task Completed_session_receives_completed_ttl()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var (store, recovery, prefix) =
            CreateServices(redis);

        var session = CreateSession();

        Assert.True(await store.CreateAsync(session));

        var attempt = CompletePuzzle(session);

        session.Status = PracticeSessionStatus.Completed;
        session.CompletedAtUtc = DateTime.UtcNow;

        Assert.Equal(
            PracticeUpdateResult.Success,
            (await store.TryUpdateAsync(
                session, 0, Operation())).Result);

        await recovery.AcknowledgeAsync(
            session.Id, [attempt.Id]);

        var ttl = await redis.Database.KeyTimeToLiveAsync(
            PracticeRedisKeys.Session(prefix, session.Id));

        Assert.NotNull(ttl);

        Assert.InRange(
            ttl.Value,
            TimeSpan.FromHours(23),
            TimeSpan.FromHours(24));
    }

    [RedisFact]
    public async Task Stale_snapshot_cannot_restore_acknowledged_attempt()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var (store, recovery, _) = CreateServices(redis);
        var session = CreateSession();

        Assert.True(await store.CreateAsync(session));

        var attempt = CompletePuzzle(session);

        Assert.Equal(
            PracticeUpdateResult.Success,
            (await store.TryUpdateAsync(
                session, 0, Operation())).Result);

        var stale = Assert.IsType<PracticeSession>(
            await store.GetAsync(session.Id));

        await recovery.AcknowledgeAsync(
            session.Id, [attempt.Id]);

        stale.CurrentPuzzleId = 2;
        stale.UsedPuzzleIds.Add(2);
        stale.CurrentOutcome = null;
        stale.CurrentMoveIndex = 1;
        stale.CurrentCorrectMoves = 0;
        stale.CurrentWrongMoves = 0;
        stale.CurrentHintCount = 0;
        stale.HintedMoveIndices.Clear();

        Assert.Equal(
            PracticeUpdateResult.Success,
            (await store.TryUpdateAsync(
                stale, 1, Operation(2))).Result);

        var loaded = Assert.IsType<PracticeSession>(
            await store.GetAsync(session.Id));

        Assert.Empty(loaded.PendingAttempts);
        Assert.Equal(2L, loaded.Version);
        Assert.Equal(2, loaded.CurrentPuzzleId);
    }
}