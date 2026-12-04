using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class PuzzleCacheServiceTests
{
    private const string TestFen =
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1";

    [PostgresFact]
    public async Task GetAsync_CacheMiss_LoadsPuzzleFromDatabase()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        await using var provider = CreateProvider(database);
        using var service = CreateService(provider);

        var result = await service.GetAsync(puzzleId);

        Assert.NotNull(result);
        Assert.Equal(puzzleId, result.Id);
        Assert.Equal(TestFen, result.Fen);
        Assert.Equal(1200, result.Rating);
        Assert.True(result.IsActive);

        Assert.Equal(
            new[] { "e2e4", "e7e5" },
            result.Moves.ToArray());
    }

    [PostgresFact]
    public async Task GetAsync_CacheHit_ReturnsSameInstance()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        await using var provider = CreateProvider(database);
        using var service = CreateService(provider);

        var first = await service.GetAsync(puzzleId);
        var second = await service.GetAsync(puzzleId);

        Assert.NotNull(first);
        Assert.NotNull(second);
        Assert.Same(first, second);
    }

    [PostgresFact]
    public async Task GetAsync_CacheHit_PreservesCachedSnapshot()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        await using var provider = CreateProvider(database);
        using var service = CreateService(provider);

        var first = await service.GetAsync(puzzleId);

        await UpdatePuzzleAsync(
            database,
            puzzleId,
            1800,
            "d2d4 d7d5");

        var second = await service.GetAsync(puzzleId);

        Assert.NotNull(first);
        Assert.NotNull(second);
        Assert.Same(first, second);
        Assert.Equal(1200, second.Rating);

        Assert.Equal(
            new[] { "e2e4", "e7e5" },
            second.Moves.ToArray());
    }

    [PostgresFact]
    public async Task GetAsync_NonexistentPuzzle_ReturnsNull()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await using var provider = CreateProvider(database);
        using var service = CreateService(provider);

        var result = await service.GetAsync(int.MaxValue);

        Assert.Null(result);
    }

    [PostgresFact]
    public async Task GetAsync_InvalidPuzzleIds_ReturnNull()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await using var provider = CreateProvider(database);
        using var service = CreateService(provider);

        foreach (var puzzleId in new[]
        {
            0,
            -1,
            -100,
            int.MinValue
        })
        {
            var result = await service.GetAsync(puzzleId);

            Assert.Null(result);
        }
    }

    [PostgresFact]
    public async Task GetAsync_ParsesMovesAndRemovesEmptyEntries()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(
            database,
            moves: "  e2e4   e7e5   g1f3  ");

        await using var provider = CreateProvider(database);
        using var service = CreateService(provider);

        var result = await service.GetAsync(puzzleId);

        Assert.NotNull(result);

        Assert.Equal(
            new[] { "e2e4", "e7e5", "g1f3" },
            result.Moves.ToArray());
    }

    [PostgresFact]
    public async Task GetAsync_InactivePuzzle_PreservesActiveFlag()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(
            database,
            isActive: false);

        await using var provider = CreateProvider(database);
        using var service = CreateService(provider);

        var result = await service.GetAsync(puzzleId);

        Assert.NotNull(result);
        Assert.False(result.IsActive);
    }

    [PostgresFact]
    public async Task GetAsync_DifferentPuzzleIds_ReturnDifferentSnapshots()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var firstId = await SeedPuzzleAsync(
            database,
            rating: 1200);

        var secondId = await SeedPuzzleAsync(
            database,
            rating: 2500);

        await using var provider = CreateProvider(database);
        using var service = CreateService(provider);

        var first = await service.GetAsync(firstId);
        var second = await service.GetAsync(secondId);

        Assert.NotNull(first);
        Assert.NotNull(second);
        Assert.NotSame(first, second);
        Assert.Equal(firstId, first.Id);
        Assert.Equal(secondId, second.Id);
        Assert.Equal(1200, first.Rating);
        Assert.Equal(2500, second.Rating);
    }

    [PostgresFact]
    public async Task Invalidate_ExistingPuzzle_RemovesCachedSnapshot()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        await using var provider = CreateProvider(database);
        using var service = CreateService(provider);

        var first = await service.GetAsync(puzzleId);

        service.Invalidate(puzzleId);

        var second = await service.GetAsync(puzzleId);

        Assert.NotNull(first);
        Assert.NotNull(second);
        Assert.NotSame(first, second);
        Assert.Equal(first.Id, second.Id);
    }

    [PostgresFact]
    public async Task Invalidate_UpdatedPuzzle_ReloadsCurrentDatabaseValues()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        await using var provider = CreateProvider(database);
        using var service = CreateService(provider);

        var first = await service.GetAsync(puzzleId);

        await UpdatePuzzleAsync(
            database,
            puzzleId,
            2200,
            "d2d4 d7d5");

        service.Invalidate(puzzleId);

        var second = await service.GetAsync(puzzleId);

        Assert.NotNull(first);
        Assert.NotNull(second);
        Assert.NotSame(first, second);
        Assert.Equal(1200, first.Rating);
        Assert.Equal(2200, second.Rating);

        Assert.Equal(
            new[] { "d2d4", "d7d5" },
            second.Moves.ToArray());
    }

    [PostgresFact]
    public async Task Invalidate_DeletedPuzzle_ReturnsNullOnNextLoad()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        await using var provider = CreateProvider(database);
        using var service = CreateService(provider);

        Assert.NotNull(
            await service.GetAsync(puzzleId));

        await using (var context = database.CreateContext())
        {
            var puzzle = await context.Puzzles
                .SingleAsync(x => x.Id == puzzleId);

            context.Puzzles.Remove(puzzle);

            await context.SaveChangesAsync();
        }

        service.Invalidate(puzzleId);

        var result = await service.GetAsync(puzzleId);

        Assert.Null(result);
    }

    [PostgresFact]
    public async Task Invalidate_DoesNotRemoveOtherCachedPuzzles()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var firstId = await SeedPuzzleAsync(database);
        var secondId = await SeedPuzzleAsync(database);

        await using var provider = CreateProvider(database);
        using var service = CreateService(provider);

        var first = await service.GetAsync(firstId);
        var second = await service.GetAsync(secondId);

        service.Invalidate(firstId);

        var reloadedFirst = await service.GetAsync(firstId);
        var cachedSecond = await service.GetAsync(secondId);

        Assert.NotNull(first);
        Assert.NotNull(second);
        Assert.NotNull(reloadedFirst);
        Assert.NotSame(first, reloadedFirst);
        Assert.Same(second, cachedSecond);
    }

    [Fact]
    public void Invalidate_NonexistentPuzzle_DoesNotThrow()
    {
        using var provider =
            new ServiceCollection().BuildServiceProvider();

        using var service = CreateService(provider);

        var exception = Record.Exception(
            () => service.Invalidate(123456));

        Assert.Null(exception);
    }

    [PostgresFact]
    public async Task GetAsync_CancelledCacheMiss_ThrowsCancellationException()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        await using var provider = CreateProvider(database);
        using var service = CreateService(provider);

        using var cancellation = new CancellationTokenSource();

        cancellation.Cancel();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            async () =>
            {
                await service.GetAsync(
                    puzzleId,
                    cancellation.Token);
            });

        // İptal edilen istek sonraki erişimleri
        // veya cache kilidini bozmamalıdır.
        var result = await service.GetAsync(puzzleId);

        Assert.NotNull(result);
    }

    [PostgresFact]
    public async Task GetAsync_CachedMoves_CannotBeModifiedInPlace()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        await using var provider = CreateProvider(database);
        using var service = CreateService(provider);

        var first = await service.GetAsync(puzzleId);

        Assert.NotNull(first);

        var modifiedMoves = first.Moves.SetItem(
            0,
            "a2a4");

        var second = await service.GetAsync(puzzleId);

        Assert.NotNull(second);
        Assert.Equal("a2a4", modifiedMoves[0]);
        Assert.Equal("e2e4", first.Moves[0]);
        Assert.Equal("e2e4", second.Moves[0]);
        Assert.Same(first, second);
    }

    [PostgresFact]
    public async Task GetAsync_CapacityLimit_DoesNotRetainAllPuzzles()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var firstId = await SeedPuzzleAsync(database);
        var secondId = await SeedPuzzleAsync(database);

        await using var provider = CreateProvider(database);

        using var service = CreateService(
            provider,
            new PuzzleCacheSettings
            {
                MaxEntries = 1,
                SlidingExpirationMinutes = 30,
                AbsoluteExpirationMinutes = 120
            });

        var first = await service.GetAsync(firstId);
        var second = await service.GetAsync(secondId);

        var firstAgain = await service.GetAsync(firstId);
        var secondAgain = await service.GetAsync(secondId);

        Assert.NotNull(first);
        Assert.NotNull(second);
        Assert.NotNull(firstAgain);
        Assert.NotNull(secondAgain);

        Assert.False(
            ReferenceEquals(first, firstAgain) &&
            ReferenceEquals(second, secondAgain));
    }

    [PostgresFact]
    public async Task GetAsync_MissingPuzzle_CanBeLoadedAfterInsertion()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await using var provider = CreateProvider(database);
        using var service = CreateService(provider);

        const int puzzleId = 987654;

        Assert.Null(
            await service.GetAsync(puzzleId));

        await SeedPuzzleAsync(
            database,
            explicitId: puzzleId);

        var result = await service.GetAsync(puzzleId);

        Assert.NotNull(result);
        Assert.Equal(puzzleId, result.Id);
    }

    private static ServiceProvider CreateProvider(
        PostgresTestDatabase database)
    {
        var services = new ServiceCollection();

        services.AddDbContext<ApplicationDbContext>(
            options =>
                options.UseNpgsql(database.ConnectionString));

        return services.BuildServiceProvider(
            new ServiceProviderOptions
            {
                ValidateScopes = true,
                ValidateOnBuild = true
            });
    }

    private static PuzzleCacheService CreateService(
        IServiceProvider provider,
        PuzzleCacheSettings? settings = null)
    {
        return new PuzzleCacheService(
            provider.GetRequiredService<IServiceScopeFactory>(),
            Options.Create(
                settings ?? new PuzzleCacheSettings()),
            NullLogger<PuzzleCacheService>.Instance);
    }

    private static async Task<int> SeedPuzzleAsync(
        PostgresTestDatabase database,
        string moves = "e2e4 e7e5",
        int rating = 1200,
        bool isActive = true,
        int? explicitId = null)
    {
        await using var context = database.CreateContext();

        var puzzle = new Puzzle
        {
            LichessPuzzleId = $"cache-{Guid.NewGuid():N}",
            Fen = TestFen,
            Moves = moves,
            Rating = rating,
            Popularity = 100,
            Themes = "opening",
            IsActive = isActive
        };

        if (explicitId.HasValue)
        {
            puzzle.Id = explicitId.Value;
        }

        context.Puzzles.Add(puzzle);

        await context.SaveChangesAsync();

        return puzzle.Id;
    }

    private static async Task UpdatePuzzleAsync(
        PostgresTestDatabase database,
        int puzzleId,
        int rating,
        string moves)
    {
        await using var context = database.CreateContext();

        var puzzle = await context.Puzzles
            .SingleAsync(x => x.Id == puzzleId);

        puzzle.Rating = rating;
        puzzle.Moves = moves;

        await context.SaveChangesAsync();
    }
}