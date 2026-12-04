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
public sealed class PuzzleCacheConcurrencyTests
{
    private const string TestFen =
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1";

    [PostgresFact]
    public async Task GetAsync_ConcurrentRequests_LoadPuzzleOnlyOnce()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        var interceptor = new PuzzleQueryCounter();

        await using var provider =
            CreateProvider(database, interceptor);

        using var service = CreateService(provider);

        var results = await ExecuteConcurrentlyAsync(
            100,
            () => service.GetAsync(puzzleId));

        var first = results[0];

        Assert.NotNull(first);

        Assert.All(
            results,
            result => Assert.Same(first, result));

        Assert.Equal(1, interceptor.QueryCount);
    }

    [PostgresFact]
    public async Task GetAsync_WarmCache_DoesNotQueryDatabase()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        var interceptor = new PuzzleQueryCounter();

        await using var provider =
            CreateProvider(database, interceptor);

        using var service = CreateService(provider);

        var first = await service.GetAsync(puzzleId);

        Assert.NotNull(first);
        Assert.Equal(1, interceptor.QueryCount);

        var results = await ExecuteConcurrentlyAsync(
            100,
            () => service.GetAsync(puzzleId));

        Assert.All(
            results,
            result => Assert.Same(first, result));

        Assert.Equal(1, interceptor.QueryCount);
    }

    [PostgresFact]
    public async Task GetAsync_DifferentPuzzles_LoadEachPuzzleOnlyOnce()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleIds = new List<int>();

        for (var index = 0; index < 10; index++)
        {
            puzzleIds.Add(
                await SeedPuzzleAsync(database));
        }

        var interceptor = new PuzzleQueryCounter();

        await using var provider =
            CreateProvider(database, interceptor);

        using var service = CreateService(provider);

        var gate = new TaskCompletionSource<bool>(
            TaskCreationOptions.RunContinuationsAsynchronously);

        var tasks = puzzleIds
            .SelectMany(puzzleId =>
                Enumerable.Range(0, 10)
                    .Select(async _ =>
                    {
                        await gate.Task;

                        return await service.GetAsync(
                            puzzleId);
                    }))
            .ToArray();

        gate.SetResult(true);

        var results = await Task.WhenAll(tasks);

        Assert.All(
            results,
            result => Assert.NotNull(result));

        Assert.Equal(10, interceptor.QueryCount);

        var groups = results.GroupBy(
            result => result!.Id);

        Assert.Equal(10, groups.Count());

        foreach (var group in groups)
        {
            var first = group.First();

            Assert.Equal(10, group.Count());

            Assert.All(
                group,
                result => Assert.Same(first, result));
        }
    }

    [PostgresFact]
    public async Task GetAsync_AfterInvalidation_ReloadsOnlyOnce()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        var interceptor = new PuzzleQueryCounter();

        await using var provider =
            CreateProvider(database, interceptor);

        using var service = CreateService(provider);

        var original = await service.GetAsync(puzzleId);

        Assert.NotNull(original);
        Assert.Equal(1, interceptor.QueryCount);

        service.Invalidate(puzzleId);

        var results = await ExecuteConcurrentlyAsync(
            100,
            () => service.GetAsync(puzzleId));

        var reloaded = results[0];

        Assert.NotNull(reloaded);
        Assert.NotSame(original, reloaded);

        Assert.All(
            results,
            result => Assert.Same(reloaded, result));

        Assert.Equal(2, interceptor.QueryCount);
    }

    [PostgresFact]
    public async Task GetAsync_ConcurrentCancellation_DoesNotCorruptCache()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        var interceptor = new PuzzleQueryCounter();

        await using var provider =
            CreateProvider(database, interceptor);

        using var service = CreateService(provider);

        using var cancellation =
            new CancellationTokenSource();

        cancellation.Cancel();

        var cancelledRequests = ExecuteConcurrentlyAsync(
            20,
            async () =>
            {
                try
                {
                    await service.GetAsync(
                        puzzleId,
                        cancellation.Token);
                }
                catch (OperationCanceledException)
                {
                    // İptal edilen isteğin beklenen sonucu.
                }

                return true;
            });

        var validRequests = ExecuteConcurrentlyAsync(
            50,
            () => service.GetAsync(puzzleId));

        await Task.WhenAll(
            cancelledRequests,
            validRequests);

        var results = await validRequests;
        var first = results[0];

        Assert.NotNull(first);

        Assert.All(
            results,
            result => Assert.Same(first, result));

        var final = await service.GetAsync(puzzleId);

        Assert.Same(first, final);
        Assert.Equal(1, interceptor.QueryCount);
    }

    [PostgresFact]
    public async Task GetAsync_ConcurrentRequests_ReturnConsistentPuzzleData()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        var interceptor = new PuzzleQueryCounter();

        await using var provider =
            CreateProvider(database, interceptor);

        using var service = CreateService(provider);

        var results = await ExecuteConcurrentlyAsync(
            100,
            () => service.GetAsync(puzzleId));

        Assert.All(results, result =>
        {
            Assert.NotNull(result);

            Assert.Equal(puzzleId, result.Id);
            Assert.Equal(TestFen, result.Fen);
            Assert.Equal(1500, result.Rating);
            Assert.True(result.IsActive);

            Assert.Equal(
                new[] { "e2e4", "e7e5", "g1f3" },
                result.Moves.ToArray());
        });

        Assert.Equal(1, interceptor.QueryCount);
    }

    private static async Task<T[]> ExecuteConcurrentlyAsync<T>(
        int requestCount,
        Func<Task<T>> operation)
    {
        var gate = new TaskCompletionSource<bool>(
            TaskCreationOptions.RunContinuationsAsynchronously);

        var tasks = Enumerable
            .Range(0, requestCount)
            .Select(async _ =>
            {
                await gate.Task;

                return await operation();
            })
            .ToArray();

        gate.SetResult(true);

        return await Task.WhenAll(tasks);
    }

    private static ServiceProvider CreateProvider(
        PostgresTestDatabase database,
        PuzzleQueryCounter interceptor)
    {
        var services = new ServiceCollection();

        services.AddDbContext<ApplicationDbContext>(
            options =>
            {
                options.UseNpgsql(
                    database.ConnectionString);

                options.AddInterceptors(interceptor);
            });

        return services.BuildServiceProvider(
            new ServiceProviderOptions
            {
                ValidateScopes = true,
                ValidateOnBuild = true
            });
    }

    private static PuzzleCacheService CreateService(
        IServiceProvider provider)
    {
        return new PuzzleCacheService(
            provider.GetRequiredService<IServiceScopeFactory>(),
            Options.Create(new PuzzleCacheSettings
            {
                MaxEntries = 10_000,
                SlidingExpirationMinutes = 30,
                AbsoluteExpirationMinutes = 120
            }),
            NullLogger<PuzzleCacheService>.Instance);
    }

    private static async Task<int> SeedPuzzleAsync(
        PostgresTestDatabase database)
    {
        await using var context =
            database.CreateContext();

        var puzzle = new Puzzle
        {
            LichessPuzzleId = $"concurrency-{Guid.NewGuid():N}",
            Fen = TestFen,
            Moves = "e2e4 e7e5 g1f3",
            Rating = 1500,
            Popularity = 100,
            Themes = "opening",
            IsActive = true
        };

        context.Puzzles.Add(puzzle);

        await context.SaveChangesAsync();

        return puzzle.Id;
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
            CountPuzzleQuery(command);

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
            CountPuzzleQuery(command);

            return base.ReaderExecutingAsync(
                command,
                eventData,
                result,
                cancellationToken);
        }

        private void CountPuzzleQuery(
            DbCommand command)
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