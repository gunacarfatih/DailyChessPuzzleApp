using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using StackExchange.Redis;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class RedisGameSessionFailoverTests
{
    private const string ServiceName = "checkrix-stage4";

    [RedisFailoverFact]
    public async Task Replicated_terminal_state_survives_sentinel_primary_promotion()
    {
        var options = ConfigurationOptions.Parse(
            Environment.GetEnvironmentVariable("DCP_TEST_REDIS_FAILOVER")!);
        Assert.Equal(ServiceName, options.ServiceName);
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(45));
        using var sentinel = await ConnectionMultiplexer.SentinelConnectAsync(options);
        var sentinelServer = sentinel.GetServer(options.EndPoints.Single());
        var previousPrimary = await sentinelServer.SentinelGetMasterAddressByNameAsync(ServiceName);
        Assert.NotNull(previousPrimary);
        using var managed = await ConnectionMultiplexer.ConnectAsync(options);
        var settings = new GameSessionSettings { KeyPrefix = $"dcp_test:failover:{Guid.NewGuid():N}" };
        var store = new RedisGameSessionStore(managed, Options.Create(settings));
        var session = new GameSession { Id = 1, Type = GameSessionType.Daily, PuzzleId = 1, UserId = 1 };
        var operation = new GameSessionOperation
        {
            OperationId = Guid.NewGuid(),
            Type = GameSessionOperationType.Move,
            Move = "e7e5"
        };
        var key = GameSessionRedisKeys.Session(settings.KeyPrefix, session.Type, session.Id);
        var operations = GameSessionRedisKeys.Operations(settings.KeyPrefix, session.Type, session.Id);
        var marker = GameSessionRedisKeys.Unfinalized(settings.KeyPrefix, session.Type, session.Id);
        var redis = managed.GetDatabase();

        try
        {
            Assert.True(await store.CreateAsync(session));
            session.Status = GameSessionStatus.Solved;
            session.CompletedAtUtc = DateTime.UtcNow;
            Assert.Equal(GameSessionUpdateResult.Success,
                (await store.TryApplyOperationAsync(session, 0, operation, "{}")).Result);
            session.Status = GameSessionStatus.PendingFinalization;
            Assert.Equal(GameSessionUpdateResult.Success, await store.TryUpdateAsync(session, 1));

            // Acknowledge the test's replication precondition before promoting a replica.
            await EventuallyAsync(async () =>
                await redis.KeyExistsAsync(marker, CommandFlags.DemandReplica) &&
                await redis.HashExistsAsync(operations, operation.OperationId.ToString("N"), CommandFlags.DemandReplica),
                timeout.Token);
            await sentinelServer.SentinelFailoverAsync(ServiceName);

            await EventuallyAsync(async () =>
                await sentinelServer.SentinelGetMasterAddressByNameAsync(ServiceName) is { } primary &&
                !primary.Equals(previousPrimary) &&
                Equals(await redis.IdentifyEndpointAsync(key, CommandFlags.DemandMaster), primary),
                timeout.Token);

            var recovered = Assert.IsType<GameSession>(await store.GetAsync(session.Type, session.Id));
            Assert.Equal(GameSessionStatus.PendingFinalization, recovered.Status);
            var replay = await store.GetOperationAsync(session.Type, session.Id, operation.OperationId, 1, null);
            Assert.Equal("{}", replay?.ResponseJson);
            recovered.Status = GameSessionStatus.Finalized;
            Assert.Equal(GameSessionUpdateResult.Success, await store.TryUpdateAsync(recovered, recovered.Version));
            Assert.False(await redis.KeyExistsAsync(marker));
        }
        finally
        {
            await redis.KeyDeleteAsync([key, operations, marker]);
        }
    }

    private static async Task EventuallyAsync(Func<Task<bool>> condition, CancellationToken cancellationToken)
    {
        while (true)
        {
            cancellationToken.ThrowIfCancellationRequested();
            try
            {
                if (await condition().WaitAsync(cancellationToken))
                    return;
            }
            catch (Exception exception) when (exception is RedisException or RedisTimeoutException)
            {
                // Connections and routing can be unavailable while Sentinel promotes the replica.
            }
            await Task.Delay(200, cancellationToken);
        }
    }

    public sealed class RedisFailoverFactAttribute : FactAttribute
    {
        public RedisFailoverFactAttribute()
        {
            if (string.IsNullOrWhiteSpace(Environment.GetEnvironmentVariable("DCP_TEST_REDIS_FAILOVER")))
                Skip = "Set DCP_TEST_REDIS_FAILOVER only for a disposable checkrix-stage4 Sentinel topology.";
        }
    }
}
