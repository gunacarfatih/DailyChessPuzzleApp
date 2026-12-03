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

        session.Status = GameSessionStatus.Finalized;
        Assert.Equal(GameSessionUpdateResult.Success, await store.TryUpdateAsync(session, 2));
        var sessionTtl = (await redis.Database.KeyTimeToLiveAsync(sessionKey))!.Value;
        var operationTtl = (await redis.Database.KeyTimeToLiveAsync(operationsKey))!.Value;
        Assert.InRange(sessionTtl, TimeSpan.FromHours(23), TimeSpan.FromHours(24));
        Assert.InRange((sessionTtl - operationTtl).Duration(), TimeSpan.Zero, TimeSpan.FromSeconds(5));

        var replay = await store.TryApplyOperationAsync(session, 3, move, "{\"replayed\":true}");
        Assert.Equal(GameSessionUpdateResult.AlreadyProcessed, replay.Result);
        Assert.Equal("{}", replay.OperationRecord!.ResponseJson);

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
}
