using System.Data.Common;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class PuzzleCacheExpirationTests
{
    [PostgresFact]
    public async Task Cache_hit_before_sliding_expiration()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        var clock = new ManualTimeProvider();

        using var provider = CreateProvider(database);
        using var service = CreateService(provider, clock);

        var first = await service.GetAsync(puzzleId);

        Assert.NotNull(first);

        clock.Advance(TimeSpan.FromMinutes(29));

        var second = await service.GetAsync(puzzleId);

        Assert.Same(first, second);
    }

    [PostgresFact]
    public async Task Cache_miss_after_sliding_expiration()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        var clock = new ManualTimeProvider();
        var counter = new PuzzleQueryCounter();

        using var provider = CreateProvider(database, counter);
        using var service = CreateService(provider, clock);

        var first = await service.GetAsync(puzzleId);

        Assert.NotNull(first);
        Assert.Equal(1, counter.QueryCount);

        clock.Advance(TimeSpan.FromMinutes(31));

        var second = await service.GetAsync(puzzleId);

        Assert.NotNull(second);
        Assert.NotSame(first, second);
        Assert.Equal(2, counter.QueryCount);
    }

    [PostgresFact]
    public async Task Cache_access_renews_sliding_expiration()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        var clock = new ManualTimeProvider();
        var counter = new PuzzleQueryCounter();

        using var provider = CreateProvider(database, counter);
        using var service = CreateService(provider, clock);

        var first = await service.GetAsync(puzzleId);

        Assert.NotNull(first);

        clock.Advance(TimeSpan.FromMinutes(20));

        var second = await service.GetAsync(puzzleId);

        Assert.Same(first, second);

        clock.Advance(TimeSpan.FromMinutes(20));

        var third = await service.GetAsync(puzzleId);

        Assert.Same(first, third);
        Assert.Equal(1, counter.QueryCount);

        clock.Advance(TimeSpan.FromMinutes(31));

        var fourth = await service.GetAsync(puzzleId);

        Assert.NotNull(fourth);
        Assert.NotSame(first, fourth);
        Assert.Equal(2, counter.QueryCount);
    }

    [PostgresFact]
    public async Task Cache_hit_before_absolute_expiration()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        var clock = new ManualTimeProvider();
        var counter = new PuzzleQueryCounter();

        using var provider = CreateProvider(database, counter);
        using var service = CreateService(provider, clock);

        var first = await service.GetAsync(puzzleId);

        Assert.NotNull(first);

        // Keep the sliding expiration alive.
        for (var i = 0; i < 5; i++)
        {
            clock.Advance(TimeSpan.FromMinutes(20));

            var cached = await service.GetAsync(puzzleId);

            Assert.Same(first, cached);
        }

        // Total elapsed time: 119 minutes.
        clock.Advance(TimeSpan.FromMinutes(19));

        var last = await service.GetAsync(puzzleId);

        Assert.Same(first, last);
        Assert.Equal(1, counter.QueryCount);
    }

    [PostgresFact]
    public async Task Absolute_expiration_overrides_sliding_renewal()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        var clock = new ManualTimeProvider();
        var counter = new PuzzleQueryCounter();

        using var provider = CreateProvider(database, counter);
        using var service = CreateService(provider, clock);

        var first = await service.GetAsync(puzzleId);

        Assert.NotNull(first);

        for (var i = 0; i < 5; i++)
        {
            clock.Advance(TimeSpan.FromMinutes(20));

            var cached = await service.GetAsync(puzzleId);

            Assert.Same(first, cached);
        }

        // Total elapsed time: 119 minutes.
        clock.Advance(TimeSpan.FromMinutes(19));

        Assert.Same(
            first,
            await service.GetAsync(puzzleId));

        // Total elapsed time: 121 minutes.
        clock.Advance(TimeSpan.FromMinutes(2));

        var reloaded = await service.GetAsync(puzzleId);

        Assert.NotNull(reloaded);
        Assert.NotSame(first, reloaded);
        Assert.Equal(2, counter.QueryCount);
    }

    [PostgresFact]
    public async Task Expired_cache_reloads_updated_database_values()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        var clock = new ManualTimeProvider();
        var counter = new PuzzleQueryCounter();

        using var provider = CreateProvider(database, counter);
        using var service = CreateService(provider, clock);

        var first = await service.GetAsync(puzzleId);

        Assert.NotNull(first);
        Assert.Equal(1500, first.Rating);

        await using (var context = database.CreateContext())
        {
            var puzzle = await context.Puzzles
                .SingleAsync(x => x.Id == puzzleId);

            puzzle.Rating = 2200;
            puzzle.Moves = "d2d4 d7d5";

            await context.SaveChangesAsync();
        }

        clock.Advance(TimeSpan.FromMinutes(10));

        var cached = await service.GetAsync(puzzleId);

        Assert.Same(first, cached);
        Assert.Equal(1500, cached!.Rating);

        clock.Advance(TimeSpan.FromMinutes(31));

        var reloaded = await service.GetAsync(puzzleId);

        Assert.NotNull(reloaded);
        Assert.NotSame(first, reloaded);
        Assert.Equal(2200, reloaded.Rating);

        Assert.Equal(
            new[] { "d2d4", "d7d5" },
            reloaded.Moves.ToArray());

        Assert.Equal(2, counter.QueryCount);
    }

    [PostgresFact]
    public async Task Concurrent_requests_after_expiration_reload_only_once()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        var clock = new ManualTimeProvider();
        var counter = new PuzzleQueryCounter();

        using var provider = CreateProvider(database, counter);
        using var service = CreateService(provider, clock);

        var first = await service.GetAsync(puzzleId);

        Assert.NotNull(first);
        Assert.Equal(1, counter.QueryCount);

        clock.Advance(TimeSpan.FromMinutes(31));

        var startGate = new TaskCompletionSource<bool>(
            TaskCreationOptions.RunContinuationsAsynchronously);

        using var cancellation =
            new CancellationTokenSource(
                TimeSpan.FromSeconds(30));

        var tasks = Enumerable.Range(0, 100)
            .Select(async _ =>
            {
                await startGate.Task.WaitAsync(
                    cancellation.Token);

                return await service.GetAsync(
                    puzzleId,
                    cancellation.Token);
            })
            .ToArray();

        startGate.SetResult(true);

        var results = await Task.WhenAll(tasks);

        Assert.Equal(100, results.Length);
        Assert.Equal(2, counter.QueryCount);

        var reloaded = results[0];

        Assert.NotNull(reloaded);
        Assert.NotSame(first, reloaded);

        Assert.All(results, result =>
        {
            Assert.NotNull(result);
            Assert.Same(reloaded, result);
        });
    }

    [PostgresFact]
    public async Task Reloaded_cache_entry_receives_new_expiration_periods()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        var clock = new ManualTimeProvider();
        var counter = new PuzzleQueryCounter();

        using var provider = CreateProvider(database, counter);
        using var service = CreateService(provider, clock);

        var first = await service.GetAsync(puzzleId);

        Assert.NotNull(first);

        clock.Advance(TimeSpan.FromMinutes(31));

        var second = await service.GetAsync(puzzleId);

        Assert.NotNull(second);
        Assert.NotSame(first, second);
        Assert.Equal(2, counter.QueryCount);

        // Keep the new entry alive for another 100 minutes.
        for (var i = 0; i < 5; i++)
        {
            clock.Advance(TimeSpan.FromMinutes(20));

            Assert.Same(
                second,
                await service.GetAsync(puzzleId));
        }

        clock.Advance(TimeSpan.FromMinutes(19));

        Assert.Same(
            second,
            await service.GetAsync(puzzleId));

        Assert.Equal(2, counter.QueryCount);

        // The second entry has now existed for 121 minutes.
        clock.Advance(TimeSpan.FromMinutes(2));

        var third = await service.GetAsync(puzzleId);

        Assert.NotNull(third);
        Assert.NotSame(second, third);
        Assert.Equal(3, counter.QueryCount);
    }

    private static ServiceProvider CreateProvider(
        PostgresTestDatabase database,
        params IInterceptor[] interceptors)
    {
        var services = new ServiceCollection();

        services.AddDbContext<ApplicationDbContext>(
            options =>
            {
                options.UseNpgsql(database.ConnectionString);

                if (interceptors.Length > 0)
                {
                    options.AddInterceptors(interceptors);
                }
            });

        return services.BuildServiceProvider(
            new ServiceProviderOptions
            {
                ValidateScopes = true,
                ValidateOnBuild = true
            });
    }

    private static PuzzleCacheService CreateService(
        ServiceProvider provider,
        TimeProvider clock)
    {
        var settings = Options.Create(
            new PuzzleCacheSettings
            {
                MaxEntries = 10_000,
                SlidingExpirationMinutes = 30,
                AbsoluteExpirationMinutes = 120
            });

        return new PuzzleCacheService(
            provider.GetRequiredService<IServiceScopeFactory>(),
            settings,
            NullLogger<PuzzleCacheService>.Instance,
            clock);
    }

    private static async Task<int> SeedPuzzleAsync(
        PostgresTestDatabase database)
    {
        await using var context = database.CreateContext();

        var puzzle = new Puzzle
        {
            LichessPuzzleId =
                $"expiration-{Guid.NewGuid():N}",

            Fen =
                "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",

            Moves = "e2e4 e7e5",
            Rating = 1500,
            Popularity = 100,
            Themes = "opening",
            IsActive = true
        };

        context.Puzzles.Add(puzzle);

        await context.SaveChangesAsync();

        return puzzle.Id;
    }

    private sealed class ManualTimeProvider : TimeProvider
    {
        private long _utcTicks =
            new DateTimeOffset(
                2026, 1, 1,
                0, 0, 0,
                TimeSpan.Zero).Ticks;

        public override DateTimeOffset GetUtcNow()
        {
            return new DateTimeOffset(
                Interlocked.Read(ref _utcTicks),
                TimeSpan.Zero);
        }

        public void Advance(TimeSpan duration)
        {
            if (duration < TimeSpan.Zero)
            {
                throw new ArgumentOutOfRangeException(
                    nameof(duration));
            }

            Interlocked.Add(
                ref _utcTicks,
                duration.Ticks);
        }
    }

    private sealed class PuzzleQueryCounter
        : DbCommandInterceptor
    {
        private int _queryCount;

        public int QueryCount =>
            Volatile.Read(ref _queryCount);

        public override InterceptionResult<DbDataReader>
            ReaderExecuting(
                DbCommand command,
                CommandEventData eventData,
                InterceptionResult<DbDataReader> result)
        {
            Count(command);

            return base.ReaderExecuting(
                command,
                eventData,
                result);
        }

        public override ValueTask<
            InterceptionResult<DbDataReader>>
            ReaderExecutingAsync(
                DbCommand command,
                CommandEventData eventData,
                InterceptionResult<DbDataReader> result,
                CancellationToken cancellationToken = default)
        {
            Count(command);

            return base.ReaderExecutingAsync(
                command,
                eventData,
                result,
                cancellationToken);
        }

        private void Count(DbCommand command)
        {
            if (command.CommandText.Contains(
                    "SELECT",
                    StringComparison.OrdinalIgnoreCase) &&
                command.CommandText.Contains(
                    "\"Puzzles\"",
                    StringComparison.OrdinalIgnoreCase))
            {
                Interlocked.Increment(ref _queryCount);
            }
        }
    }
}