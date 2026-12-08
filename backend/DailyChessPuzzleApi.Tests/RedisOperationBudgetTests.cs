using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class RedisOperationBudgetTests
{
    [RedisFact]
    public async Task Rejected_payloads_do_not_consume_version_or_budget_and_full_sessions_still_replay()
    {
        await using var db = await RedisTestDatabase.CreateAsync();
        var settings = new GameSessionSettings
        {
            KeyPrefix = db.CreateKey("budget"), MaxOperationsPerSession = 1, MaxOperationResponseBytes = 4
        };
        var store = new RedisGameSessionStore(db.Connection, Options.Create(settings));
        var game = new GameSession { Id = 1, PuzzleId = 1, ClientId = "budget", Type = GameSessionType.Daily };
        Assert.True(await store.CreateAsync(game));
        var hint = new GameSessionOperation { Type = GameSessionOperationType.Hint, OperationId = Guid.NewGuid() };
        game.UsedHint = true;
        game.HintCount = 1;
        game.LastHintMoveIndex = game.CurrentMoveIndex;
        var oversized = await store.TryApplyOperationAsync(game, 0, hint, "12345");
        Assert.Equal(GameSessionUpdateResult.OperationResponseTooLarge, oversized.Result);
        Assert.False((await store.GetAsync(game.Type, game.Id))!.UsedHint);
        var accepted = await store.TryApplyOperationAsync(game, 0, hint, "null");
        Assert.Equal(GameSessionUpdateResult.Success, accepted.Result);
        var other = new GameSessionOperation { Type = GameSessionOperationType.Hint, OperationId = Guid.NewGuid() };
        var denied = await store.TryApplyOperationAsync(game, 1, other, "{}");
        Assert.Equal(GameSessionUpdateResult.OperationLimitExceeded, denied.Result);
        var replay = await store.TryApplyOperationAsync(game, 1, hint, "{}");
        Assert.Equal(GameSessionUpdateResult.AlreadyProcessed, replay.Result);
        Assert.Equal("null", replay.OperationRecord!.ResponseJson);
        Assert.Equal(1, (await store.GetAsync(game.Type, game.Id))!.Version);
        Assert.Null(await store.GetOperationAsync(game.Type, game.Id, other.OperationId, null, "budget"));
    }
}
