using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Rush;
using DailyChessPuzzleApi.Services.Rush;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging.Abstractions;
using System.Reflection;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class RushOutboxIntegrationTests
{
    private static async Task<RushLeaderboardOutbox> SeedAsync(
        ApplicationDbContext context,
        DateTime? processedAt = null,
        DateTime? nextAttempt = null)
    {
        var item = new RushLeaderboardOutbox
        {
            DurationSeconds = 180,
            CountryCode = "TR",
            PlayedOn = DateOnly.FromDateTime(DateTime.UtcNow),
            CreatedAtUtc = DateTime.UtcNow.AddHours(-1),
            ProcessedAtUtc = processedAt,
            NextAttemptAtUtc = nextAttempt,
            RetryCount = 0
        };

        context.RushLeaderboardOutboxes.Add(item);

        await context.SaveChangesAsync();

        return item;
    }

    private static RushLeaderboardOutboxWorker CreateWorker(
        IServiceProvider services)
    {
        return new RushLeaderboardOutboxWorker(
            services.GetRequiredService<IServiceScopeFactory>(),
            services.GetRequiredService<RushLeaderboardCache>(),
            services.GetRequiredService<RushLeaderboardPublisher>(),
            NullLogger<RushLeaderboardOutboxWorker>.Instance);
    }

    private static async Task<bool> ProcessAsync(
        RushLeaderboardOutboxWorker worker)
    {
        var method = typeof(RushLeaderboardOutboxWorker)
            .GetMethod(
                "ProcessOneAsync",
                BindingFlags.Instance | BindingFlags.NonPublic);

        Assert.NotNull(method);

        var task = Assert.IsAssignableFrom<Task<bool>>(
            method.Invoke(
                worker,
                new object[] { CancellationToken.None }));

        return await task;
    }

    private static async Task CleanupAsync(
        RushLeaderboardOutboxWorker worker)
    {
        var method = typeof(RushLeaderboardOutboxWorker)
            .GetMethod(
                "CleanupAsync",
                BindingFlags.Instance | BindingFlags.NonPublic);

        Assert.NotNull(method);

        var task = Assert.IsAssignableFrom<Task>(
            method.Invoke(
                worker,
                new object[] { CancellationToken.None }));

        await task;
    }

    [PostgresRedisFact]
    public async Task Pending_outbox_is_processed()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        await using var context = database.CreateContext();

        var item = await SeedAsync(context);

        using var worker = CreateWorker(factory.Services);

        Assert.True(await ProcessAsync(worker));

        context.ChangeTracker.Clear();

        var restored = await context.RushLeaderboardOutboxes
            .SingleAsync(x => x.Id == item.Id);

        Assert.NotNull(restored.ProcessedAtUtc);
        Assert.Null(restored.NextAttemptAtUtc);
        Assert.Equal(0, restored.RetryCount);
    }

    [PostgresRedisFact]
    public async Task Processed_outbox_is_not_processed_again()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        await using var context = database.CreateContext();

        await SeedAsync(context, DateTime.UtcNow);

        using var worker = CreateWorker(factory.Services);

        Assert.False(await ProcessAsync(worker));
    }

    [PostgresRedisFact]
    public async Task Future_retry_is_not_processed_early()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        await using var context = database.CreateContext();

        var item = await SeedAsync(
            context,
            nextAttempt: DateTime.UtcNow.AddMinutes(10));

        using var worker = CreateWorker(factory.Services);

        Assert.False(await ProcessAsync(worker));

        context.ChangeTracker.Clear();

        var restored = await context.RushLeaderboardOutboxes
            .SingleAsync(x => x.Id == item.Id);

        Assert.Null(restored.ProcessedAtUtc);
        Assert.NotNull(restored.NextAttemptAtUtc);
    }

    [PostgresRedisFact]
    public async Task Due_retry_can_be_processed()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        await using var context = database.CreateContext();

        var item = await SeedAsync(
            context,
            nextAttempt: DateTime.UtcNow.AddMinutes(-1));

        item.RetryCount = 2;

        await context.SaveChangesAsync();

        using var worker = CreateWorker(factory.Services);

        Assert.True(await ProcessAsync(worker));

        context.ChangeTracker.Clear();

        var restored = await context.RushLeaderboardOutboxes
            .SingleAsync(x => x.Id == item.Id);

        Assert.NotNull(restored.ProcessedAtUtc);
        Assert.Null(restored.NextAttemptAtUtc);
        Assert.Equal(2, restored.RetryCount);
    }

    [PostgresRedisFact]
    public async Task Concurrent_workers_process_outbox_once()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        await using var context = database.CreateContext();

        await SeedAsync(context);

        using var first = CreateWorker(factory.Services);
        using var second = CreateWorker(factory.Services);

        var results = await Task.WhenAll(
            ProcessAsync(first),
            ProcessAsync(second));

        Assert.Single(results, x => x);

        context.ChangeTracker.Clear();

        var restored = await context.RushLeaderboardOutboxes
            .SingleAsync();

        Assert.NotNull(restored.ProcessedAtUtc);
    }

    [PostgresRedisFact]
    public async Task Cleanup_preserves_pending_and_recent_records()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        await using var context = database.CreateContext();

        var old = await SeedAsync(
            context, DateTime.UtcNow.AddDays(-8));

        var recent = await SeedAsync(
            context, DateTime.UtcNow.AddDays(-1));

        var pending = await SeedAsync(context);

        using var worker = CreateWorker(factory.Services);

        await CleanupAsync(worker);

        context.ChangeTracker.Clear();

        Assert.False(await context.RushLeaderboardOutboxes
            .AnyAsync(x => x.Id == old.Id));

        Assert.True(await context.RushLeaderboardOutboxes
            .AnyAsync(x => x.Id == recent.Id));

        Assert.True(await context.RushLeaderboardOutboxes
            .AnyAsync(x => x.Id == pending.Id));
    }
}