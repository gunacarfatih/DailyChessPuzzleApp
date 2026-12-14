using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BattleRedisQueueTests
{
    private static RedisBattleQueueStore CreateStore(
        RedisTestDatabase redis)
    {
        return new RedisBattleQueueStore(
            redis.Connection,
            Options.Create(new GameSessionSettings
            {
                KeyPrefix = redis.CreateKey("battle-queue")
            }),
            Options.Create(new BattleSettings()));
    }

    [RedisFact]
    public async Task Player_can_join_queue()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var queue = CreateStore(redis);

        var result = await queue.EnqueueAsync(1, 1200, 180);

        Assert.Equal(BattleQueueStatus.Queued, result.Status);

        var entry = Assert.IsType<BattleQueueEntry>(
            await queue.GetAsync(1));

        Assert.Equal(1, entry.UserId);
        Assert.Equal(1200, entry.Rating);
        Assert.Equal(180, entry.DurationSeconds);
        Assert.NotEqual(Guid.Empty, entry.TicketId);
    }

    [RedisFact]
    public async Task Duplicate_enqueue_preserves_original_ticket()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var queue = CreateStore(redis);

        var first = await queue.EnqueueAsync(1, 1200, 180);
        var second = await queue.EnqueueAsync(1, 1400, 180);

        Assert.Equal(BattleQueueStatus.Queued, first.Status);
        Assert.Equal(BattleQueueStatus.AlreadyQueued, second.Status);

        var entry = Assert.IsType<BattleQueueEntry>(
            await queue.GetAsync(1));

        Assert.Equal(first.Entry!.TicketId, entry.TicketId);
        Assert.Equal(1200, entry.Rating);
    }

    [RedisFact]
    public async Task Player_cannot_join_both_duration_queues()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var queue = CreateStore(redis);

        await queue.EnqueueAsync(1, 1200, 180);

        var second = await queue.EnqueueAsync(1, 1200, 300);

        Assert.Equal(
            BattleQueueStatus.AlreadyQueued,
            second.Status);

        Assert.Single(await queue.GetCandidatesAsync(180));
        Assert.Empty(await queue.GetCandidatesAsync(300));
    }

    [RedisFact]
    public async Task Different_durations_are_isolated()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var queue = CreateStore(redis);

        await queue.EnqueueAsync(1, 1200, 180);
        await queue.EnqueueAsync(2, 1200, 300);

        var shortQueue =
            await queue.GetCandidatesAsync(180);

        var longQueue =
            await queue.GetCandidatesAsync(300);

        Assert.Equal(1, Assert.Single(shortQueue).UserId);
        Assert.Equal(2, Assert.Single(longQueue).UserId);
    }

    [RedisFact]
    public async Task Correct_ticket_can_cancel_queue()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var queue = CreateStore(redis);

        var result = await queue.EnqueueAsync(1, 1200, 180);

        Assert.Equal(
            BattleQueueStatus.Cancelled,
            await queue.CancelAsync(1, result.Entry!.TicketId));

        Assert.Null(await queue.GetAsync(1));
        Assert.Empty(await queue.GetCandidatesAsync(180));
    }

    [RedisFact]
    public async Task Incorrect_ticket_cannot_cancel_queue()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var queue = CreateStore(redis);

        var result = await queue.EnqueueAsync(1, 1200, 180);

        var cancelled = await queue.CancelAsync(
            1, Guid.NewGuid());

        Assert.NotEqual(
            BattleQueueStatus.Cancelled,
            cancelled);

        Assert.Equal(
            result.Entry!.TicketId,
            (await queue.GetAsync(1))!.TicketId);
    }

    [RedisFact]
    public async Task Old_ticket_cannot_cancel_new_queue_entry()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var queue = CreateStore(redis);

        var first = await queue.EnqueueAsync(1, 1200, 180);

        await queue.CancelAsync(1, first.Entry!.TicketId);

        var second = await queue.EnqueueAsync(1, 1200, 300);

        Assert.NotEqual(
            first.Entry.TicketId,
            second.Entry!.TicketId);

        Assert.NotEqual(
            BattleQueueStatus.Cancelled,
            await queue.CancelAsync(1, first.Entry.TicketId));

        Assert.Equal(
            second.Entry.TicketId,
            (await queue.GetAsync(1))!.TicketId);
    }

    [RedisFact]
    public async Task Concurrent_enqueue_creates_one_ticket()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var queue = CreateStore(redis);

        var results = await Task.WhenAll(
            queue.EnqueueAsync(1, 1200, 180),
            queue.EnqueueAsync(1, 1200, 180));

        Assert.Single(results,
            x => x.Status == BattleQueueStatus.Queued);

        Assert.Single(results,
            x => x.Status == BattleQueueStatus.AlreadyQueued);

        Assert.Single(await queue.GetCandidatesAsync(180));
    }

    [RedisFact]
    public async Task Unsupported_duration_is_rejected()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var queue = CreateStore(redis);

        await Assert.ThrowsAsync<ArgumentOutOfRangeException>(
            () => queue.EnqueueAsync(1, 1200, 60));

        Assert.Null(await queue.GetAsync(1));
    }

    [RedisFact]
    public async Task Matching_removes_both_queue_entries()
    {
        await using var redis =
            await RedisTestDatabase.CreateAsync();

        var queue = CreateStore(redis);

        var first = await queue.EnqueueAsync(1, 1200, 180);
        var second = await queue.EnqueueAsync(2, 1200, 180);

        var session = BattleTestSessions.Create();

        session.Status = BattleMatchStatus.Waiting;
        session.CreatedAtUtc = DateTime.UtcNow;
        session.StartedAtUtc = null;
        session.DeadlineUtc = null;

        session.PlayerA.IsConnected = false;
        session.PlayerB.IsConnected = false;
        session.PlayerA.IsReady = false;
        session.PlayerB.IsReady = false;

        var result = await queue.TryMatchAsync(
            first.Entry!, second.Entry!, session);

        Assert.Equal(BattleQueueStatus.Matched, result);
        Assert.Null(await queue.GetAsync(1));
        Assert.Null(await queue.GetAsync(2));
        Assert.Empty(await queue.GetCandidatesAsync(180));
    }
}