using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BattleRedisSessionTests
{
    private static RedisBattleSessionStore CreateStore(
        RedisTestDatabase redis)
    {
        return new RedisBattleSessionStore(
            redis.Connection,
            Options.Create(new GameSessionSettings
            {
                KeyPrefix = redis.CreateKey("battle")
            }));
    }

    private static BattleSession CreateSession()
    {
        var session = BattleTestSessions.Create();

        session.CreatedAtUtc = DateTime.UtcNow;
        session.StartedAtUtc = null;
        session.DeadlineUtc = null;
        session.Status = BattleMatchStatus.Waiting;

        session.PlayerA.IsReady = false;
        session.PlayerB.IsReady = false;
        session.PlayerA.IsConnected = false;
        session.PlayerB.IsConnected = false;

        return session;
    }

    [RedisFact]
    public async Task Created_session_can_be_loaded()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();

        Assert.Equal(
            BattleUpdateResult.Success,
            await store.CreateAsync(session));

        var persisted = Assert.IsType<BattleSession>(
            await store.GetAsync(session.Id));

        Assert.Equal(session.Id, persisted.Id);
        Assert.Equal(session.Status, persisted.Status);
        Assert.Equal(1, persisted.PlayerA.UserId);
        Assert.Equal(2, persisted.PlayerB.UserId);
        Assert.Equal(2, persisted.Puzzles.Count);
        Assert.Equal(0, persisted.Version);
    }

    [RedisFact]
    public async Task Both_players_resolve_same_active_match()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();

        Assert.Equal(
            BattleUpdateResult.Success,
            await store.CreateAsync(session));

        Assert.Equal(session.Id,
            (await store.GetActiveAsync(1))!.Id);

        Assert.Equal(session.Id,
            (await store.GetActiveAsync(2))!.Id);

        Assert.Null(await store.GetActiveAsync(999));
    }

    [RedisFact]
    public async Task Player_cannot_own_two_matches()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);

        var first = CreateSession();
        var second = CreateSession();

        second.PlayerB.UserId = 3;

        Assert.Equal(
            BattleUpdateResult.Success,
            await store.CreateAsync(first));

        Assert.Equal(
            BattleUpdateResult.PlayerAlreadyInMatch,
            await store.CreateAsync(second));

        Assert.Null(await store.GetAsync(second.Id));
        Assert.Null(await store.GetActiveAsync(3));

        Assert.Equal(first.Id,
            (await store.GetActiveAsync(1))!.Id);
    }

    [RedisFact]
    public async Task Concurrent_creation_reserves_player_once()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);

        var first = CreateSession();
        var second = CreateSession();

        second.PlayerB.UserId = 3;

        var results = await Task.WhenAll(
            store.CreateAsync(first),
            store.CreateAsync(second));

        Assert.Single(results,
            x => x == BattleUpdateResult.Success);

        Assert.Single(results,
            x => x == BattleUpdateResult.PlayerAlreadyInMatch);
    }

    [RedisFact]
    public async Task Created_match_is_recoverable()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();

        await store.CreateAsync(session);

        Assert.Contains(
            session.Id,
            await store.GetRecoverableAsync());
    }

    [RedisFact]
    public async Task Missing_match_returns_null()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);

        Assert.Null(await store.GetAsync(Guid.NewGuid()));
        Assert.Null(await store.GetActiveAsync(1));
    }

    [RedisFact]
    public async Task Concurrent_updates_accept_only_one_version()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();

        Assert.Equal(
            BattleUpdateResult.Success,
            await store.CreateAsync(session));

        var first = Assert.IsType<BattleSession>(
            await store.GetAsync(session.Id));

        var second = Assert.IsType<BattleSession>(
            await store.GetAsync(session.Id));

        first.Version = 1;
        first.PlayerA.IsReady = true;

        second.Version = 1;
        second.PlayerB.IsReady = true;

        var results = await Task.WhenAll(
            store.TryUpdateAsync(first, 0),
            store.TryUpdateAsync(second, 0));

        Assert.Single(results,
            x => x.Result == BattleUpdateResult.Success);

        Assert.Single(results,
            x => x.Result == BattleUpdateResult.VersionConflict);

        var persisted = Assert.IsType<BattleSession>(
            await store.GetAsync(session.Id));

        Assert.Equal(1, persisted.Version);

        Assert.NotEqual(
            persisted.PlayerA.IsReady,
            persisted.PlayerB.IsReady);
    }

    [RedisFact]
    public async Task Invalid_version_increment_is_rejected()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();

        await store.CreateAsync(session);

        session.Version = 5;

        var result = await store.TryUpdateAsync(session, 0);

        Assert.Equal(
            BattleUpdateResult.VersionConflict,
            result.Result);

        Assert.Equal(0,
            (await store.GetAsync(session.Id))!.Version);
    }

    [RedisFact]
    public async Task Player_identity_cannot_be_replaced()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();

        await store.CreateAsync(session);

        session.PlayerA.UserId = 999;
        session.Version = 1;

        var result = await store.TryUpdateAsync(session, 0);

        Assert.NotEqual(
            BattleUpdateResult.Success,
            result.Result);

        Assert.Equal(1,
            (await store.GetAsync(session.Id))!.PlayerA.UserId);
    }

    [RedisFact]
    public async Task Finalization_releases_both_player_keys()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var session = CreateSession();

        Assert.Equal(
            BattleUpdateResult.Success,
            await store.CreateAsync(session));

        session.Status = BattleMatchStatus.Cancelled;
        session.CompletionReason =
            BattleCompletionReason.ServerFailure;

        session.CompletedAtUtc = DateTime.UtcNow;
        session.Version = 1;

        Assert.Equal(
            BattleUpdateResult.Success,
            (await store.TryUpdateAsync(session, 0)).Result);

        session.IsFinalized = true;
        session.Version = 2;

        Assert.Equal(
            BattleUpdateResult.Success,
            (await store.TryUpdateAsync(session, 1)).Result);

        Assert.Null(await store.GetActiveAsync(1));
        Assert.Null(await store.GetActiveAsync(2));

        Assert.DoesNotContain(
            session.Id,
            await store.GetRecoverableAsync());

        var persisted = Assert.IsType<BattleSession>(
            await store.GetAsync(session.Id));

        Assert.True(persisted.IsFinalized);
        Assert.Equal(BattleMatchStatus.Cancelled, persisted.Status);
        Assert.Equal(2, persisted.Puzzles.Count);
    }

    [RedisFact]
    public async Task Finalized_players_can_start_another_match()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var store = CreateStore(redis);
        var first = CreateSession();

        Assert.Equal(
            BattleUpdateResult.Success,
            await store.CreateAsync(first));

        first.Status = BattleMatchStatus.Cancelled;
        first.CompletionReason =
            BattleCompletionReason.ServerFailure;

        first.CompletedAtUtc = DateTime.UtcNow;
        first.Version = 1;

        Assert.Equal(
            BattleUpdateResult.Success,
            (await store.TryUpdateAsync(first, 0)).Result);

        first.IsFinalized = true;
        first.Version = 2;

        Assert.Equal(
            BattleUpdateResult.Success,
            (await store.TryUpdateAsync(first, 1)).Result);

        var second = CreateSession();

        Assert.Equal(
            BattleUpdateResult.Success,
            await store.CreateAsync(second));

        Assert.Equal(second.Id,
            (await store.GetActiveAsync(1))!.Id);
    }

    private static BattleSession CreateActiveSecuritySession()
    {
        var session = BattleTestSessions.Create();
        var now = DateTime.UtcNow;

        session.CreatedAtUtc = now;
        session.StartedAtUtc = now;
        session.DeadlineUtc = now.AddSeconds(session.DurationSeconds);
        session.Status = BattleMatchStatus.Active;

        return session;
    }

    [RedisFact]
    public async Task Action_version_requires_operation()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();
        var store = CreateStore(redis);
        var session = CreateActiveSecuritySession();

        Assert.Equal(BattleUpdateResult.Success,
            await store.CreateAsync(session));

        var proposed = (await store.GetAsync(session.Id))!;
        proposed.Version++;
        proposed.PlayerA.ActionVersion++;

        var result = await store.TryUpdateAsync(
            proposed, session.Version);

        Assert.Equal(BattleUpdateResult.InvalidStatus, result.Result);

        var saved = (await store.GetAsync(session.Id))!;
        Assert.Equal(0L, saved.PlayerA.ActionVersion);
    }

    [RedisFact]
    public async Task Actor_can_advance_own_action_version()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();
        var store = CreateStore(redis);
        var session = CreateActiveSecuritySession();

        Assert.Equal(BattleUpdateResult.Success,
            await store.CreateAsync(session));

        var proposed = (await store.GetAsync(session.Id))!;
        proposed.Version++;
        proposed.PlayerA.ActionVersion++;

        var operation = new BattleOperationRecord(
            Guid.NewGuid(),
            session.PlayerA.UserId,
            "action-a",
            proposed.Version,
            "{}");

        var result = await store.TryUpdateAsync(
            proposed, session.Version, operation);

        Assert.Equal(BattleUpdateResult.Success, result.Result);

        var saved = (await store.GetAsync(session.Id))!;

        Assert.Equal(1L, saved.PlayerA.ActionVersion);
        Assert.Equal(0L, saved.PlayerB.ActionVersion);
    }

    [RedisFact]
    public async Task Actor_cannot_advance_opponent_action_version()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();
        var store = CreateStore(redis);
        var session = CreateActiveSecuritySession();

        Assert.Equal(BattleUpdateResult.Success,
            await store.CreateAsync(session));

        var proposed = (await store.GetAsync(session.Id))!;
        proposed.Version++;
        proposed.PlayerA.ActionVersion++;
        proposed.PlayerB.ActionVersion++;

        var operation = new BattleOperationRecord(
            Guid.NewGuid(),
            session.PlayerA.UserId,
            "invalid-action",
            proposed.Version,
            "{}");

        var result = await store.TryUpdateAsync(
            proposed, session.Version, operation);

        Assert.Equal(BattleUpdateResult.InvalidStatus, result.Result);

        var saved = (await store.GetAsync(session.Id))!;

        Assert.Equal(0L, saved.PlayerA.ActionVersion);
        Assert.Equal(0L, saved.PlayerB.ActionVersion);
    }

    [RedisFact]
    public async Task Actor_cannot_skip_action_versions()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();
        var store = CreateStore(redis);
        var session = CreateActiveSecuritySession();

        Assert.Equal(BattleUpdateResult.Success,
            await store.CreateAsync(session));

        var proposed = (await store.GetAsync(session.Id))!;
        proposed.Version++;
        proposed.PlayerA.ActionVersion += 2;

        var operation = new BattleOperationRecord(
            Guid.NewGuid(),
            session.PlayerA.UserId,
            "invalid-version",
            proposed.Version,
            "{}");

        var result = await store.TryUpdateAsync(
            proposed, session.Version, operation);

        Assert.Equal(BattleUpdateResult.InvalidStatus, result.Result);
    }

    [RedisFact]
    public async Task Replayed_operation_does_not_apply_twice()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();
        var store = CreateStore(redis);
        var session = CreateActiveSecuritySession();

        Assert.Equal(BattleUpdateResult.Success,
            await store.CreateAsync(session));

        var proposed = (await store.GetAsync(session.Id))!;
        proposed.Version++;
        proposed.PlayerA.ActionVersion++;
        proposed.PlayerA.WrongMoves++;

        var operation = new BattleOperationRecord(
            Guid.NewGuid(),
            session.PlayerA.UserId,
            "wrong-move",
            proposed.Version,
            "{}");

        var first = await store.TryUpdateAsync(
            proposed, session.Version, operation);

        var second = await store.TryUpdateAsync(
            proposed, session.Version, operation);

        Assert.Equal(BattleUpdateResult.Success, first.Result);
        Assert.Equal(BattleUpdateResult.AlreadyProcessed, second.Result);

        var saved = (await store.GetAsync(session.Id))!;

        Assert.Equal(1, saved.PlayerA.WrongMoves);
        Assert.Equal(1L, saved.PlayerA.ActionVersion);
    }

    [RedisFact]
    public async Task Operation_id_cannot_be_reused_with_new_fingerprint()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();
        var store = CreateStore(redis);
        var session = CreateActiveSecuritySession();

        Assert.Equal(BattleUpdateResult.Success,
            await store.CreateAsync(session));

        var proposed = (await store.GetAsync(session.Id))!;
        proposed.Version++;
        proposed.PlayerA.ActionVersion++;

        var operation = new BattleOperationRecord(
            Guid.NewGuid(),
            session.PlayerA.UserId,
            "original",
            proposed.Version,
            "{}");

        Assert.Equal(BattleUpdateResult.Success,
            (await store.TryUpdateAsync(
                proposed, session.Version, operation)).Result);

        var changed = operation with
        {
            Fingerprint = "changed"
        };

        var result = await store.TryUpdateAsync(
            proposed, session.Version, changed);

        Assert.Equal(BattleUpdateResult.OperationConflict, result.Result);
    }

    [RedisFact]
    public async Task Both_players_can_apply_independent_actions()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();
        var store = CreateStore(redis);
        var session = CreateActiveSecuritySession();

        Assert.Equal(BattleUpdateResult.Success,
            await store.CreateAsync(session));

        var first = (await store.GetAsync(session.Id))!;
        var second = (await store.GetAsync(session.Id))!;

        first.Version++;
        first.PlayerA.ActionVersion++;
        first.PlayerA.WrongMoves++;

        second.Version++;
        second.PlayerB.ActionVersion++;
        second.PlayerB.WrongMoves++;

        var operationA = new BattleOperationRecord(
            Guid.NewGuid(), session.PlayerA.UserId,
            "player-a", first.Version, "{}");

        var operationB = new BattleOperationRecord(
            Guid.NewGuid(), session.PlayerB.UserId,
            "player-b", second.Version, "{}");

        var results = await Task.WhenAll(
            store.TryUpdateAsync(first, session.Version, operationA),
            store.TryUpdateAsync(second, session.Version, operationB));

        Assert.Single(results,
            x => x.Result == BattleUpdateResult.Success);

        Assert.Single(results,
            x => x.Result == BattleUpdateResult.VersionConflict);

        var latest = (await store.GetAsync(session.Id))!;
        var expectedVersion = latest.Version;

        BattleOperationRecord retry;

        if (latest.PlayerA.ActionVersion == 0)
        {
            latest.PlayerA.ActionVersion++;
            latest.PlayerA.WrongMoves++;

            retry = operationA with
            {
                AppliedVersion = expectedVersion + 1
            };
        }
        else
        {
            latest.PlayerB.ActionVersion++;
            latest.PlayerB.WrongMoves++;

            retry = operationB with
            {
                AppliedVersion = expectedVersion + 1
            };
        }

        latest.Version++;

        Assert.Equal(BattleUpdateResult.Success,
            (await store.TryUpdateAsync(
                latest, expectedVersion, retry)).Result);

        var saved = (await store.GetAsync(session.Id))!;

        Assert.Equal(1L, saved.PlayerA.ActionVersion);
        Assert.Equal(1L, saved.PlayerB.ActionVersion);
        Assert.Equal(1, saved.PlayerA.WrongMoves);
        Assert.Equal(1, saved.PlayerB.WrongMoves);
    }

    [RedisFact]
    public async Task Completed_winner_cannot_be_replaced()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();
        var store = CreateStore(redis);
        var session = CreateActiveSecuritySession();

        Assert.Equal(BattleUpdateResult.Success,
            await store.CreateAsync(session));

        var completed = (await store.GetAsync(session.Id))!;
        completed.Version++;
        completed.Status = BattleMatchStatus.Completed;
        completed.CompletionReason = BattleCompletionReason.PlayerForfeit;
        completed.CompletedAtUtc = DateTime.UtcNow;
        completed.WinnerUserId = session.PlayerA.UserId;

        Assert.Equal(BattleUpdateResult.Success,
            (await store.TryUpdateAsync(
                completed, session.Version)).Result);

        var proposed = (await store.GetAsync(session.Id))!;
        proposed.Version++;
        proposed.IsFinalized = true;
        proposed.WinnerUserId = session.PlayerB.UserId;

        var result = await store.TryUpdateAsync(
            proposed, completed.Version);

        Assert.Equal(BattleUpdateResult.InvalidStatus, result.Result);

        var saved = (await store.GetAsync(session.Id))!;

        Assert.Equal(session.PlayerA.UserId, saved.WinnerUserId);
        Assert.False(saved.IsFinalized);
    }
}