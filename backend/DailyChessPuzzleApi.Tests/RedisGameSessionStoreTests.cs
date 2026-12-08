using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class RedisGameSessionStoreTests
{
    [RedisFact]
    public async Task Operation_replays_and_expires_with_finalized_session()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();
        var settings = new GameSessionSettings { KeyPrefix = redis.CreateKey("game") };
        var store = new RedisGameSessionStore(redis.Connection, Options.Create(settings));
        var session = new GameSession
        {
            Id = 1,
            Type = GameSessionType.Daily,
            PuzzleId = 1,
            UserId = 1
        };
        Assert.True(await store.CreateAsync(session));
        var sessionKey = GameSessionRedisKeys.Session(settings.KeyPrefix, session.Type, session.Id);
        var operationsKey = GameSessionRedisKeys.Operations(settings.KeyPrefix, session.Type, session.Id);
        Assert.InRange((await redis.Database.KeyTimeToLiveAsync(sessionKey))!.Value,
            TimeSpan.FromHours(47), TimeSpan.FromHours(48));

        var operationId = Guid.NewGuid();
        var move = new GameSessionOperation
        {
            OperationId = operationId,
            Type = GameSessionOperationType.Move,
            Move = "e7e5",
            ExpectedMoveIndex = 1
        };
        session.Status = GameSessionStatus.Solved;
        Assert.Equal(GameSessionUpdateResult.Success,
            (await store.TryApplyOperationAsync(session, 0, move, "{}")).Result);

        session.Status = GameSessionStatus.PendingFinalization;
        Assert.Equal(GameSessionUpdateResult.Success, await store.TryUpdateAsync(session, 1));
        Assert.Null(await redis.Database.KeyTimeToLiveAsync(sessionKey));
        Assert.True(await redis.Database.KeyExistsAsync(operationsKey));
        var pending = new List<GameSession>();
        await foreach (var item in store.GetUnfinalizedAsync())
            pending.Add(item);
        Assert.Equal(GameSessionStatus.PendingFinalization, Assert.Single(pending).Status);

        Assert.True(await redis.Database.KeyDeleteAsync(sessionKey));
        var recovered = Assert.IsType<GameSession>(await store.GetAsync(session.Type, session.Id));
        Assert.Equal(GameSessionStatus.PendingFinalization, recovered.Status);
        Assert.Equal(session.Version, recovered.Version);
        session = recovered;

        session.Status = GameSessionStatus.Finalized;
        Assert.Equal(GameSessionUpdateResult.Success, await store.TryUpdateAsync(session, 2));
        await foreach (var item in store.GetUnfinalizedAsync())
            Assert.Fail($"Finalized session {item.Id} is still in the recovery scan.");

        var sessionTtl = (await redis.Database.KeyTimeToLiveAsync(sessionKey))!.Value;
        var operationTtl = (await redis.Database.KeyTimeToLiveAsync(operationsKey))!.Value;
        Assert.InRange(sessionTtl, TimeSpan.FromHours(23), TimeSpan.FromHours(24));
        Assert.InRange((sessionTtl - operationTtl).Duration(), TimeSpan.Zero, TimeSpan.FromSeconds(5));

        var replay = await store.TryApplyOperationAsync(session, 3, move, "{\"replayed\":true}");
        Assert.Equal(GameSessionUpdateResult.AlreadyProcessed, replay.Result);
        Assert.Equal("{}", replay.OperationRecord!.ResponseJson);

        var record = await store.GetOperationAsync(session.Type, session.Id, operationId, 1, null);
        Assert.Equal("{}", record?.ResponseJson);
        Assert.Null(await store.GetOperationAsync(session.Type, session.Id, operationId, 2, null));
        Assert.Null(await store.GetOperationAsync(session.Type, session.Id, operationId, null, "guest"));

        var wrongOwner = Assert.IsType<GameSession>(await store.GetAsync(session.Type, session.Id));
        wrongOwner.UserId = 2;
        var denied = await store.TryApplyOperationAsync(wrongOwner, 3, move, "{}");
        Assert.Equal(GameSessionUpdateResult.InvalidStatus, denied.Result);
        Assert.Null(denied.OperationRecord);

        var changedMove = new GameSessionOperation
        {
            OperationId = operationId,
            Type = GameSessionOperationType.Move,
            Move = "a7a6",
            ExpectedMoveIndex = 1
        };
        Assert.Equal(GameSessionUpdateResult.OperationConflict,
            (await store.TryApplyOperationAsync(session, 3, changedMove, "{}")).Result);
    }

    [RedisFact]
    public async Task Daily_reset_and_solving_move_compete_for_one_recoverable_terminal_state()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();
        var settings = new GameSessionSettings { KeyPrefix = redis.CreateKey("reset") };
        var store = new RedisGameSessionStore(redis.Connection, Options.Create(settings));
        var reset = new GameSession { Id = 1, Type = GameSessionType.Daily, PuzzleId = 9, ClientId = "guest" };
        Assert.True(await store.CreateAsync(reset));
        var move = Assert.IsType<GameSession>(await store.GetAsync(reset.Type, reset.Id));
        reset.Status = GameSessionStatus.Expired;
        move.Status = GameSessionStatus.Solved;
        move.CompletedAtUtc = DateTime.UtcNow;
        var operation = new GameSessionOperation { OperationId = Guid.NewGuid(), Type = GameSessionOperationType.Move, Move = "e7e5" };
        var resetTask = store.TryUpdateAsync(reset, 0);
        var moveTask = store.TryApplyOperationAsync(move, 0, operation, "{}");
        await Task.WhenAll(resetTask, moveTask);
        var outcomes = new[] { await resetTask, (await moveTask).Result };
        Assert.Single(outcomes, r => r == GameSessionUpdateResult.Success);
        Assert.Single(outcomes, r => r == GameSessionUpdateResult.VersionConflict);
        var terminal = Assert.IsType<GameSession>(await store.GetAsync(reset.Type, reset.Id));
        Assert.Equal(1, terminal.Version);
        Assert.Equal(outcomes[1] == GameSessionUpdateResult.Success, terminal.IsSolved);
        Assert.True(await redis.Database.KeyExistsAsync(GameSessionRedisKeys.Unfinalized(settings.KeyPrefix, reset.Type, reset.Id)));
        Assert.Null(await redis.Database.KeyTimeToLiveAsync(GameSessionRedisKeys.Session(settings.KeyPrefix, reset.Type, reset.Id)));
    }

    [RedisFact]
    public async Task Concurrent_bonus_moves_update_only_one_version()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();
        var settings = new GameSessionSettings { KeyPrefix = redis.CreateKey("game") };
        var store = new RedisGameSessionStore(redis.Connection, Options.Create(settings));
        var now = DateTime.UtcNow;
        var session = new GameSession
        {
            Id = 1,
            Type = GameSessionType.Bonus,
            PuzzleId = 1,
            UserId = 1,
            StartedAtUtc = now,
            DeadlineUtc = now.AddMinutes(5)
        };
        Assert.True(await store.CreateAsync(session));
        var competingSession = Assert.IsType<GameSession>(await store.GetAsync(session.Type, session.Id));
        var sessionKey = GameSessionRedisKeys.Session(settings.KeyPrefix, session.Type, session.Id);
        Assert.Equal(now.AddMinutes(5), competingSession.DeadlineUtc);
        Assert.InRange((await redis.Database.KeyTimeToLiveAsync(sessionKey))!.Value,
            TimeSpan.FromHours(23), TimeSpan.FromHours(24));

        var first = new GameSessionOperation
        {
            OperationId = Guid.NewGuid(),
            Type = GameSessionOperationType.Move,
            Move = "e7e5",
            ExpectedMoveIndex = 1
        };
        var second = new GameSessionOperation
        {
            OperationId = Guid.NewGuid(),
            Type = GameSessionOperationType.Move,
            Move = "a7a6",
            ExpectedMoveIndex = 1
        };
        session.CurrentMoveIndex = 3;
        competingSession.WrongMoves = 1;
        var results = await Task.WhenAll(
            store.TryApplyOperationAsync(session, 0, first, "{}"),
            store.TryApplyOperationAsync(competingSession, 0, second, "{}"));

        Assert.Single(results, result => result.Result == GameSessionUpdateResult.Success);
        Assert.Single(results, result => result.Result == GameSessionUpdateResult.VersionConflict);
        var persisted = Assert.IsType<GameSession>(await store.GetAsync(session.Type, session.Id));
        Assert.Equal(1, persisted.Version);
        var operationsKey = GameSessionRedisKeys.Operations(settings.KeyPrefix, session.Type, session.Id);
        Assert.Equal(1, await redis.Database.HashLengthAsync(operationsKey));
    }

    [RedisFact]
    public async Task Replayed_hint_does_not_increment_hint_count()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var settings = new GameSessionSettings
        {
            KeyPrefix = redis.CreateKey("hint-count")
        };

        var store = new RedisGameSessionStore(
            redis.Connection,
            Options.Create(settings));

        var session = new GameSession
        {
            Id = 1,
            Type = GameSessionType.Daily,
            PuzzleId = 1,
            UserId = 1,
            CurrentMoveIndex = 1
        };

        Assert.True(await store.CreateAsync(session));

        var operation = new GameSessionOperation
        {
            OperationId = Guid.NewGuid(),
            Type = GameSessionOperationType.Hint,
            ExpectedMoveIndex = 1
        };

        session.UsedHint = true;
        session.HintCount = 1;
        session.LastHintMoveIndex = 1;

        var first = await store.TryApplyOperationAsync(
            session, 0, operation, "{}");

        Assert.Equal(
            GameSessionUpdateResult.Success,
            first.Result);

        var persisted = Assert.IsType<GameSession>(
            await store.GetAsync(session.Type, session.Id));

        Assert.Equal(1, persisted.HintCount);
        Assert.Equal(1, persisted.LastHintMoveIndex);
        Assert.True(persisted.UsedHint);
        Assert.False(persisted.CanUseHint);

        var replay = await store.TryApplyOperationAsync(
            persisted, 1, operation, "{}");

        Assert.Equal(
            GameSessionUpdateResult.AlreadyProcessed,
            replay.Result);

        var final = Assert.IsType<GameSession>(
            await store.GetAsync(session.Type, session.Id));

        Assert.Equal(1, final.HintCount);
        Assert.Equal(1, final.Version);
        Assert.Equal(1, final.LastHintMoveIndex);
    }


    [RedisFact]
    public async Task Concurrent_hints_increment_count_only_once()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();

        var settings = new GameSessionSettings
        {
            KeyPrefix = redis.CreateKey("concurrent-hints")
        };

        var store = new RedisGameSessionStore(
            redis.Connection, Options.Create(settings));

        var session = new GameSession
        {
            Id = 1,
            Type = GameSessionType.Daily,
            PuzzleId = 1,
            UserId = 1,
            CurrentMoveIndex = 1
        };

        Assert.True(await store.CreateAsync(session));

        var competing = Assert.IsType<GameSession>(
            await store.GetAsync(session.Type, session.Id));

        session.UsedHint = true;
        session.HintCount = 1;
        session.LastHintMoveIndex = 1;

        competing.UsedHint = true;
        competing.HintCount = 1;
        competing.LastHintMoveIndex = 1;

        var first = new GameSessionOperation
        {
            OperationId = Guid.NewGuid(),
            Type = GameSessionOperationType.Hint,
            ExpectedMoveIndex = 1
        };

        var second = new GameSessionOperation
        {
            OperationId = Guid.NewGuid(),
            Type = GameSessionOperationType.Hint,
            ExpectedMoveIndex = 1
        };

        var results = await Task.WhenAll(
            store.TryApplyOperationAsync(session, 0, first, "{}"),
            store.TryApplyOperationAsync(competing, 0, second, "{}"));

        Assert.Single(results,
            x => x.Result == GameSessionUpdateResult.Success);

        Assert.Single(results,
            x => x.Result == GameSessionUpdateResult.VersionConflict);

        var persisted = Assert.IsType<GameSession>(
            await store.GetAsync(session.Type, session.Id));

        Assert.Equal(1, persisted.HintCount);
        Assert.Equal(1, persisted.Version);
        Assert.Equal(1, persisted.LastHintMoveIndex);
        Assert.False(persisted.CanUseHint);

        var operationsKey = GameSessionRedisKeys.Operations(
            settings.KeyPrefix, session.Type, session.Id);

        Assert.Equal(1,
            await redis.Database.HashLengthAsync(operationsKey));
    }

    [RedisFact]
    public async Task Invalid_hint_count_changes_are_rejected()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();

        var settings = new GameSessionSettings
        {
            KeyPrefix = redis.CreateKey("invalid-hint-count")
        };

        var store = new RedisGameSessionStore(
            redis.Connection, Options.Create(settings));

        var session = new GameSession
        {
            Id = 1,
            Type = GameSessionType.Daily,
            PuzzleId = 1,
            UserId = 1,
            CurrentMoveIndex = 1
        };

        Assert.True(await store.CreateAsync(session));

        session.UsedHint = true;
        session.HintCount = 1;
        session.LastHintMoveIndex = 1;

        var hint = new GameSessionOperation
        {
            OperationId = Guid.NewGuid(),
            Type = GameSessionOperationType.Hint,
            ExpectedMoveIndex = 1
        };

        Assert.Equal(
            GameSessionUpdateResult.Success,
            (await store.TryApplyOperationAsync(
                session, 0, hint, "{}")).Result);

        foreach (var invalidCount in new[] { 0, 2, 3 })
        {
            var invalid = Assert.IsType<GameSession>(
                await store.GetAsync(session.Type, session.Id));

            invalid.HintCount = invalidCount;

            var operation = new GameSessionOperation
            {
                OperationId = Guid.NewGuid(),
                Type = GameSessionOperationType.Hint,
                ExpectedMoveIndex = 1
            };

            var result = await store.TryApplyOperationAsync(
                invalid, 1, operation, "{}");

            Assert.Equal(
                GameSessionUpdateResult.InvalidStatus,
                result.Result);
        }

        var persisted = Assert.IsType<GameSession>(
            await store.GetAsync(session.Type, session.Id));

        Assert.Equal(1, persisted.HintCount);
        Assert.Equal(1, persisted.Version);
    }

    [RedisFact]
    public async Task Move_operation_cannot_increment_hint_count()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();

        var settings = new GameSessionSettings
        {
            KeyPrefix = redis.CreateKey("move-hint")
        };

        var store = new RedisGameSessionStore(
            redis.Connection, Options.Create(settings));

        var session = new GameSession
        {
            Id = 1,
            Type = GameSessionType.Daily,
            PuzzleId = 1,
            UserId = 1,
            CurrentMoveIndex = 1
        };

        Assert.True(await store.CreateAsync(session));

        session.UsedHint = true;
        session.HintCount = 1;
        session.LastHintMoveIndex = 1;

        var move = new GameSessionOperation
        {
            OperationId = Guid.NewGuid(),
            Type = GameSessionOperationType.Move,
            Move = "e7e5",
            ExpectedMoveIndex = 1
        };

        var result = await store.TryApplyOperationAsync(
            session, 0, move, "{}");

        Assert.Equal(
            GameSessionUpdateResult.InvalidStatus,
            result.Result);

        var persisted = Assert.IsType<GameSession>(
            await store.GetAsync(session.Type, session.Id));

        Assert.Equal(0, persisted.HintCount);
        Assert.Equal(0, persisted.Version);
        Assert.True(persisted.CanUseHint);
    }

    [RedisFact]
    public async Task Depleted_session_cannot_be_reactivated()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();

        var settings = new GameSessionSettings
        {
            KeyPrefix = redis.CreateKey("depleted")
        };

        var store = new RedisGameSessionStore(
            redis.Connection, Options.Create(settings));

        var session = new GameSession
        {
            Id = 1,
            Type = GameSessionType.Daily,
            PuzzleId = 1,
            UserId = 1,
            StartedAtUtc = DateTime.UtcNow.AddMinutes(-5)
        };

        Assert.True(await store.CreateAsync(session));

        session.Status = GameSessionStatus.Expired;
        session.IsScoreDepleted = true;
        session.CompletedScore = 0m;
        session.CompletedAtUtc = DateTime.UtcNow;

        Assert.Equal(
            GameSessionUpdateResult.Success,
            await store.TryUpdateAsync(session, 0));

        var invalid = Assert.IsType<GameSession>(
            await store.GetAsync(session.Type, session.Id));

        invalid.Status = GameSessionStatus.Active;
        invalid.IsScoreDepleted = false;

        Assert.Equal(
            GameSessionUpdateResult.InvalidStatus,
            await store.TryUpdateAsync(invalid, 1));

        var persisted = Assert.IsType<GameSession>(
            await store.GetAsync(session.Type, session.Id));

        Assert.True(persisted.IsScoreDepleted);
        Assert.False(persisted.IsSolved);
        Assert.False(persisted.CanUseHint);
        Assert.Equal(0m, persisted.CompletedScore);
        Assert.Equal(GameSessionStatus.Expired, persisted.Status);

        var pending = new List<GameSession>();

        await foreach (var item in store.GetUnfinalizedAsync())
            pending.Add(item);

        var recovered = Assert.Single(pending);

        Assert.True(recovered.IsScoreDepleted);
        Assert.Equal(0m, recovered.CompletedScore);
    }

    [RedisFact]
    public async Task Active_session_is_included_in_recovery_scan()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();

        var settings = new GameSessionSettings
        {
            KeyPrefix = redis.CreateKey("active-recovery")
        };

        var store = new RedisGameSessionStore(
            redis.Connection, Options.Create(settings));

        var session = new GameSession
        {
            Id = 1,
            Type = GameSessionType.Daily,
            PuzzleId = 1,
            UserId = 1,
            StartedAtUtc = DateTime.UtcNow.AddMinutes(-10)
        };

        Assert.True(await store.CreateAsync(session));

        var sessions = new List<GameSession>();

        await foreach (var item in store.GetUnfinalizedAsync())
            sessions.Add(item);

        var recovered = Assert.Single(sessions);

        Assert.Equal(session.Id, recovered.Id);
        Assert.Equal(GameSessionStatus.Active, recovered.Status);
    }


    [RedisFact]
    public async Task Legacy_session_with_used_hint_is_normalized()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();

        var settings = new GameSessionSettings
        {
            KeyPrefix = redis.CreateKey("legacy-hint")
        };

        var store = new RedisGameSessionStore(
            redis.Connection, Options.Create(settings));

        var session = new GameSession
        {
            Id = 1,
            Type = GameSessionType.Daily,
            PuzzleId = 1,
            UserId = 1,
            CurrentMoveIndex = 3
        };

        Assert.True(await store.CreateAsync(session));

        var key = GameSessionRedisKeys.Session(
            settings.KeyPrefix, session.Type, session.Id);

        var raw = await redis.Database.StringGetAsync(key);

        var json = System.Text.Json.Nodes.JsonNode
            .Parse(raw.ToString())!.AsObject();

        json["usedHint"] = true;
        json.Remove("hintCount");
        json.Remove("lastHintMoveIndex");
        json.Remove("isScoreDepleted");


        await redis.Database.StringSetAsync(
            key, json.ToJsonString(), StackExchange.Redis.Expiration.KeepTtl);

        var restored = Assert.IsType<GameSession>(
            await store.GetAsync(session.Type, session.Id));

        Assert.True(restored.UsedHint);
        Assert.Equal(1, restored.HintCount);
        Assert.Equal(3, restored.LastHintMoveIndex);
        Assert.False(restored.CanUseHint);
        Assert.False(restored.IsScoreDepleted);

        var version = restored.Version;

        restored.CurrentMoveIndex = 5;

        var move = new GameSessionOperation
        {
            OperationId = Guid.NewGuid(),
            Type = GameSessionOperationType.Move,
            Move = "e7e5",
            ExpectedMoveIndex = 3
        };

        var result = await store.TryApplyOperationAsync(
            restored, version, move, "{}");

        Assert.Equal(
            GameSessionUpdateResult.Success,
            result.Result);

        var updated = Assert.IsType<GameSession>(
            await store.GetAsync(session.Type, session.Id));

        Assert.Equal(1, updated.HintCount);
        Assert.Equal(5, updated.CurrentMoveIndex);
        Assert.True(updated.CanUseHint);
    }

}
