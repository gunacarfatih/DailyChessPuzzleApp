using DailyChessPuzzleApi.Models.Rush;
using DailyChessPuzzleApi.Services.Rush;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using StackExchange.Redis;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class RushRedisIntegrationTests
{
    private static RushSession CreateSession(
        string clientId = "guest",
        int duration = 180)
    {
        var now = DateTime.UtcNow;

        return new RushSession
        {
            Id = Guid.NewGuid(),
            ClientId = clientId,
            DurationSeconds = duration,
            CurrentPuzzleId = 1,
            CurrentMoveIndex = 1,
            UsedPuzzleIds = [1],
            StartedAtUtc = now,
            DeadlineUtc = now.AddSeconds(duration)
        };
    }

    private static async Task RunAsync(
        Func<RedisRushSessionStore, Task> test)
    {
        var connection = Environment.GetEnvironmentVariable(
            "DCP_TEST_REDIS");

        if (string.IsNullOrWhiteSpace(connection))
        {
            throw new InvalidOperationException(
                "DCP_TEST_REDIS is required.");
        }

        using var redis =
            await ConnectionMultiplexer.ConnectAsync(connection);

        var prefix = $"rush-tests:{Guid.NewGuid():N}";

        var settings = new GameSessionSettings
        {
            KeyPrefix = prefix
        };

        var store = new RedisRushSessionStore(
            redis, Options.Create(settings));

        try
        {
            await test(store);
        }
        finally
        {
            foreach (var endpoint in redis.GetEndPoints())
            {
                var server = redis.GetServer(endpoint);

                if (!server.IsConnected || server.IsReplica)
                    continue;

                await foreach (var key in server.KeysAsync(
                    redis.GetDatabase().Database,
                    $"{prefix}:*"))
                {
                    await redis.GetDatabase().KeyDeleteAsync(key);
                }
            }
        }
    }

    [RedisFact]
    public async Task Missing_session_releases_dangling_owner_for_new_start()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();
        var store = new RedisRushSessionStore(redis.Connection,
            Options.Create(new GameSessionSettings { KeyPrefix = redis.KeyPrefix }));
        var old = CreateSession();
        Assert.True(await store.CreateAsync(old));
        await redis.Database.KeyDeleteAsync(RushRedisKeys.Session(redis.KeyPrefix, old.Id));
        Assert.Null(await store.GetActiveAsync(null, old.ClientId));
        var replacement = CreateSession();
        Assert.True(await store.CreateAsync(replacement));
        Assert.Equal(replacement.Id, (await store.GetActiveAsync(null, old.ClientId))!.Id);
    }

    [RedisFact]
    public Task Move_and_abandon_have_only_one_winner_per_version()
        => RunAsync(async store =>
        {
            var move = CreateSession();
            Assert.True(await store.CreateAsync(move));
            var leave = (await store.GetAsync(move.Id))!;
            leave.Status = RushSessionStatus.Abandoned;
            leave.CompletedAtUtc = DateTime.UtcNow;
            move.Score = 1;
            var operation = new RushOperationRecord(Guid.NewGuid(), "move", 1, "{}");
            var results = await Task.WhenAll(
                store.TryUpdateAsync(move, 0, operation),
                store.TryUpdateAsync(leave, 0));
            Assert.Single(results, result => result.Result == RushUpdateResult.Success);
            var winner = (await store.GetAsync(move.Id))!;
            Assert.Equal(1, winner.Version);
            Assert.Equal(winner.Status == RushSessionStatus.Abandoned ? 0 : 1, winner.Score);
        });

    [RedisFact]
    public Task Expired_session_cannot_be_abandoned()
        => RunAsync(async store =>
        {
            var session = CreateSession(duration: 1);
            Assert.True(await store.CreateAsync(session));
            await Task.Delay(TimeSpan.FromMilliseconds(1100));
            session.Status = RushSessionStatus.Abandoned;
            session.CompletedAtUtc = DateTime.UtcNow;
            Assert.Equal(RushUpdateResult.TimeExpired,
                (await store.TryUpdateAsync(session, 0)).Result);
            session.Status = RushSessionStatus.TimeExpired;
            session.CompletedAtUtc = session.DeadlineUtc;
            Assert.Equal(RushUpdateResult.Success,
                (await store.TryUpdateAsync(session, 0)).Result);
        });

    [RedisFact]
    public Task Session_can_be_created_and_restored()
        => RunAsync(async store =>
        {
            var session = CreateSession();

            Assert.True(await store.CreateAsync(session));

            var restored = Assert.IsType<RushSession>(
                await store.GetAsync(session.Id));

            Assert.Equal(session.Id, restored.Id);
            Assert.Equal(session.ClientId, restored.ClientId);
            Assert.Equal(180, restored.DurationSeconds);
            Assert.Equal(0, restored.Score);
            Assert.Equal(0, restored.WrongMoves);
            Assert.Equal(0L, restored.Version);
            Assert.Equal(RushSessionStatus.Active, restored.Status);
        });

    [RedisFact]
    public Task Active_session_can_be_recovered()
        => RunAsync(async store =>
        {
            var session = CreateSession();

            Assert.True(await store.CreateAsync(session));

            var active = await store.GetActiveAsync(
                null, session.ClientId);

            Assert.NotNull(active);
            Assert.Equal(session.Id, active.Id);
        });

    [RedisFact]
    public Task Different_guest_cannot_find_active_session()
        => RunAsync(async store =>
        {
            Assert.True(await store.CreateAsync(
                CreateSession("guest-a")));

            Assert.Null(await store.GetActiveAsync(
                null, "guest-b"));
        });

    [RedisFact]
    public Task Same_owner_cannot_start_second_session()
        => RunAsync(async store =>
        {
            Assert.True(await store.CreateAsync(
                CreateSession("guest-a", 180)));

            Assert.False(await store.CreateAsync(
                CreateSession("guest-a", 300)));
        });

    [RedisFact]
    public Task Different_owners_can_start_sessions()
        => RunAsync(async store =>
        {
            Assert.True(await store.CreateAsync(
                CreateSession("guest-a")));

            Assert.True(await store.CreateAsync(
                CreateSession("guest-b")));
        });

    [RedisFact]
    public Task Concurrent_starts_have_one_winner()
        => RunAsync(async store =>
        {
            var tasks = Enumerable.Range(0, 20)
                .Select(_ => store.CreateAsync(
                    CreateSession("same-guest")));

            var results = await Task.WhenAll(tasks);

            Assert.Single(results, x => x);
        });

    [RedisFact]
    public Task Registered_owner_is_independent_of_client_id()
        => RunAsync(async store =>
        {
            var first = CreateSession();
            first.UserId = 42;
            first.ClientId = null;

            var second = CreateSession();
            second.UserId = 42;
            second.ClientId = null;

            Assert.True(await store.CreateAsync(first));
            Assert.False(await store.CreateAsync(second));

            var active = await store.GetActiveAsync(
                42, "another-device");

            Assert.NotNull(active);
            Assert.Equal(first.Id, active.Id);
        });

    [RedisFact]
    public Task Operation_updates_score_and_version()
        => RunAsync(async store =>
        {
            var session = CreateSession();

            Assert.True(await store.CreateAsync(session));

            session.Score = 1;

            var operation = new RushOperationRecord(
                Guid.NewGuid(),
                "fingerprint",
                1,
                "{}");

            var result = await store.TryUpdateAsync(
                session, 0, operation);

            Assert.Equal(
                RushUpdateResult.Success,
                result.Result);

            var restored = Assert.IsType<RushSession>(
                await store.GetAsync(session.Id));

            Assert.Equal(1, restored.Score);
            Assert.Equal(1L, restored.Version);
        });

    [RedisFact]
    public Task Duplicate_operation_is_not_applied_twice()
        => RunAsync(async store =>
        {
            var session = CreateSession();

            Assert.True(await store.CreateAsync(session));

            var first = (await store.GetAsync(session.Id))!;
            var duplicate = (await store.GetAsync(session.Id))!;

            first.Score = 1;
            duplicate.Score = 1;

            var operation = new RushOperationRecord(
                Guid.NewGuid(), "same", 1, "{}");

            Assert.Equal(
                RushUpdateResult.Success,
                (await store.TryUpdateAsync(
                    first, 0, operation)).Result);

            Assert.Equal(
                RushUpdateResult.AlreadyProcessed,
                (await store.TryUpdateAsync(
                    duplicate, 0, operation)).Result);

            var restored = (await store.GetAsync(session.Id))!;

            Assert.Equal(1, restored.Score);
            Assert.Equal(1L, restored.Version);
        });

    [RedisFact]
    public Task Reused_operation_id_with_other_payload_is_rejected()
        => RunAsync(async store =>
        {
            var session = CreateSession();

            Assert.True(await store.CreateAsync(session));

            var first = (await store.GetAsync(session.Id))!;
            var second = (await store.GetAsync(session.Id))!;

            var operationId = Guid.NewGuid();

            first.Score = 1;
            second.Score = 1;

            Assert.Equal(
                RushUpdateResult.Success,
                (await store.TryUpdateAsync(
                    first, 0,
                    new RushOperationRecord(
                        operationId, "first", 1, "{}"))).Result);

            Assert.Equal(
                RushUpdateResult.OperationConflict,
                (await store.TryUpdateAsync(
                    second, 0,
                    new RushOperationRecord(
                        operationId, "second", 1, "{}"))).Result);
        });

    [RedisFact]
    public Task Concurrent_operations_have_one_winner()
        => RunAsync(async store =>
        {
            var session = CreateSession();

            Assert.True(await store.CreateAsync(session));

            var copies = await Task.WhenAll(
                Enumerable.Range(0, 20)
                    .Select(_ => store.GetAsync(session.Id)));

            var tasks = copies.Select(copy =>
            {
                copy!.Score = 1;

                return store.TryUpdateAsync(
                    copy, 0,
                    new RushOperationRecord(
                        Guid.NewGuid(), "move", 1, "{}"));
            });

            var results = await Task.WhenAll(tasks);

            Assert.Single(results, x => x.Result == RushUpdateResult.Success);

            Assert.Equal(19, results.Count(
                x => x.Result == RushUpdateResult.VersionConflict));

            var restored = (await store.GetAsync(session.Id))!;

            Assert.Equal(1, restored.Score);
            Assert.Equal(1L, restored.Version);
        });

    [RedisFact]
    public Task Operation_response_can_be_recovered()
        => RunAsync(async store =>
        {
            var session = CreateSession();

            Assert.True(await store.CreateAsync(session));

            session.Score = 1;

            var operation = new RushOperationRecord(
                Guid.NewGuid(),
                "fingerprint",
                1,
                "{\"score\":1}");

            Assert.Equal(
                RushUpdateResult.Success,
                (await store.TryUpdateAsync(
                    session, 0, operation)).Result);

            var restored = await store.GetOperationAsync(
                session.Id, operation.OperationId);

            Assert.NotNull(restored);
            Assert.Equal(operation, restored);
        });

    [RedisFact]
    public Task Score_cannot_increase_by_more_than_one()
        => RunAsync(async store =>
        {
            var session = CreateSession();

            Assert.True(await store.CreateAsync(session));

            session.Score = 10;

            var result = await store.TryUpdateAsync(
                session, 0,
                new RushOperationRecord(
                    Guid.NewGuid(), "move", 1, "{}"));

            Assert.NotEqual(
                RushUpdateResult.Success, result.Result);

            Assert.Equal(
                0, (await store.GetAsync(session.Id))!.Score);
        });

    [RedisFact]
    public Task Score_and_wrong_count_cannot_increase_together()
        => RunAsync(async store =>
        {
            var session = CreateSession();

            Assert.True(await store.CreateAsync(session));

            session.Score = 1;
            session.WrongMoves = 1;

            var result = await store.TryUpdateAsync(
                session, 0,
                new RushOperationRecord(
                    Guid.NewGuid(), "move", 1, "{}"));

            Assert.NotEqual(
                RushUpdateResult.Success, result.Result);
        });

    [RedisFact]
    public Task Completed_session_releases_owner()
        => RunAsync(async store =>
        {
            var session = CreateSession();

            Assert.True(await store.CreateAsync(session));

            session.Status = RushSessionStatus.PuzzlePoolExhausted;
            session.CompletedAtUtc = DateTime.UtcNow;
            session.Score = 1;

            var result = await store.TryUpdateAsync(
                session, 0,
                new RushOperationRecord(
                    Guid.NewGuid(), "move", 1, "{}"));

            Assert.Equal(
                RushUpdateResult.Success, result.Result);

            Assert.Null(await store.GetActiveAsync(
                null, session.ClientId));

            Assert.True(await store.CreateAsync(
                CreateSession(session.ClientId!)));
        });


    [RedisFact]
    public Task Expired_session_rejects_new_operation()
        => RunAsync(async store =>
        {
            var session = CreateSession("expiry", 2);

            Assert.True(await store.CreateAsync(session));

            await Task.Delay(TimeSpan.FromSeconds(3));

            session.Score = 1;

            var operation = new RushOperationRecord(
                Guid.NewGuid(),
                "expired-operation",
                1,
                "{}");

            var result = await store.TryUpdateAsync(
                session, 0, operation);

            Assert.Equal(
                RushUpdateResult.TimeExpired,
                result.Result);

            var restored = await store.GetAsync(session.Id);

            Assert.NotNull(restored);
            Assert.Equal(0, restored.Score);
            Assert.Equal(0L, restored.Version);

            Assert.Null(await store.GetOperationAsync(
                session.Id, operation.OperationId));
        });

    [RedisFact]
    public Task Expired_session_is_discovered_by_recovery()
        => RunAsync(async store =>
        {
            var session = CreateSession("recovery", 2);

            Assert.True(await store.CreateAsync(session));

            await Task.Delay(TimeSpan.FromSeconds(3));

            var recovered = new List<RushSession>();

            await foreach (var item in store.GetRecoverableAsync())
                recovered.Add(item);

            Assert.Contains(recovered,
                x => x.Id == session.Id);

            Assert.Null(await store.GetActiveAsync(
                null, session.ClientId));
        });

    [RedisFact]
    public Task Expired_session_can_be_completed_by_recovery()
        => RunAsync(async store =>
        {
            var session = CreateSession("complete", 2);

            Assert.True(await store.CreateAsync(session));

            await Task.Delay(TimeSpan.FromSeconds(3));

            session.Status = RushSessionStatus.TimeExpired;
            session.CompletedAtUtc = session.DeadlineUtc;

            var result = await store.TryUpdateAsync(
                session, 0);

            Assert.Equal(
                RushUpdateResult.Success,
                result.Result);

            var restored = await store.GetAsync(session.Id);

            Assert.NotNull(restored);
            Assert.Equal(
                RushSessionStatus.TimeExpired,
                restored.Status);

            Assert.Equal(session.DeadlineUtc,
                restored.CompletedAtUtc);
        });

    [RedisFact]
    public Task Old_session_recovery_preserves_new_owner()
        => RunAsync(async store =>
        {
            var oldSession = CreateSession("same-owner", 2);

            Assert.True(await store.CreateAsync(oldSession));

            await Task.Delay(TimeSpan.FromSeconds(3));

            var newSession = CreateSession("same-owner");

            Assert.True(await store.CreateAsync(newSession));

            oldSession.Status = RushSessionStatus.TimeExpired;
            oldSession.CompletedAtUtc = oldSession.DeadlineUtc;

            var result = await store.TryUpdateAsync(
                oldSession, 0);

            Assert.Equal(
                RushUpdateResult.Success,
                result.Result);

            var active = await store.GetActiveAsync(
                null, "same-owner");

            Assert.NotNull(active);
            Assert.Equal(newSession.Id, active.Id);

            oldSession.IsFinalized = true;

            var finalized = await store.TryUpdateAsync(
                oldSession, oldSession.Version);

            Assert.Equal(
                RushUpdateResult.Success,
                finalized.Result);

            active = await store.GetActiveAsync(
                null, "same-owner");

            Assert.NotNull(active);
            Assert.Equal(newSession.Id, active.Id);
        });

    [RedisFact]
    public Task Active_session_cannot_be_expired_early()
        => RunAsync(async store =>
        {
            var session = CreateSession("early-expiry");

            Assert.True(await store.CreateAsync(session));

            session.Status = RushSessionStatus.TimeExpired;
            session.CompletedAtUtc = session.DeadlineUtc;

            var result = await store.TryUpdateAsync(
                session, 0);

            Assert.Equal(
                RushUpdateResult.InvalidStatus,
                result.Result);

            var restored = await store.GetAsync(session.Id);

            Assert.NotNull(restored);
            Assert.Equal(
                RushSessionStatus.Active,
                restored.Status);

            Assert.Equal(0L, restored.Version);
        });

}