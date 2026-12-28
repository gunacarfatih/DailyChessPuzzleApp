using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services.Games;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class PuzzleSelectionServiceTests
{
    [Fact]
    public void Sample_contains_only_unique_ids_in_range()
    {
        var ids = PuzzleSelectionService.CreateSample(
            1, 100000, 256, new Random(42));

        Assert.NotEmpty(ids);
        Assert.InRange(ids.Length, 1, 256);
        Assert.Equal(ids.Length, ids.Distinct().Count());

        Assert.All(ids, id =>
            Assert.InRange(id, 1, 100000));
    }

    [Fact]
    public void Sample_supports_integer_upper_boundary()
    {
        var ids = PuzzleSelectionService.CreateSample(
            int.MaxValue - 2,
            int.MaxValue,
            64,
            new Random(42));

        Assert.NotEmpty(ids);

        Assert.All(ids, id =>
            Assert.InRange(id, int.MaxValue - 2, int.MaxValue));
    }

    [Fact]
    public void Sample_rejects_invalid_arguments()
    {
        Assert.Throws<ArgumentOutOfRangeException>(() =>
            PuzzleSelectionService.CreateSample(
                100, 1, 64, new Random(42)));

        Assert.Throws<ArgumentOutOfRangeException>(() =>
            PuzzleSelectionService.CreateSample(
                1, 100, 0, new Random(42)));
    }

    [Fact]
    public async Task Cancelled_request_stops_before_database_access()
    {
        using var cts = new CancellationTokenSource();
        cts.Cancel();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => PuzzleSelectionService.SelectAsync(
                null!, null!, cts.Token));
    }

    [PostgresFact]
    public async Task Empty_pool_returns_null()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await using var context = database.CreateContext();

        var result = await PuzzleSelectionService.SelectAsync(
            context,
            context.Puzzles);

        Assert.Null(result);
    }

    [PostgresFact]
    public async Task Sampling_and_fallback_preserve_candidate_filters()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await using var context = database.CreateContext();

        context.Puzzles.AddRange(
            CreatePuzzle(1, 800, false, "fork"),
            CreatePuzzle(500, 1500, true, "fork"),
            CreatePuzzle(1000, 2600, true, "fork"),
            CreatePuzzle(1200, 1500, true, "mate"));

        await context.SaveChangesAsync();

        var filtered = context.Puzzles.Where(p =>
            p.IsActive &&
            p.Rating >= 1400 &&
            p.Rating < 1600 &&
            p.Themes == "fork");

        // First sample succeeds.
        var firstRandom = new ControlledRandom(_ => 500);

        var first = await PuzzleSelectionService.SelectAsync(
            context,
            filtered,
            random: firstRandom);

        Assert.NotNull(first);
        Assert.Equal(500, first.Id);
        Assert.Equal(1500, first.Rating);
        Assert.Equal(64, firstRandom.Calls);

        // First sample misses, second sample succeeds.
        var secondRandom = new ControlledRandom(call =>
            call <= 64 ? 1 : 500);

        var second = await PuzzleSelectionService.SelectAsync(
            context,
            filtered,
            random: secondRandom);

        Assert.NotNull(second);
        Assert.Equal(500, second.Id);
        Assert.Equal(320, secondRandom.Calls);

        // Both samples produce an ID that does not exist.
        var fallbackRandom = new ControlledRandom(_ => 400);

        var fallback = await PuzzleSelectionService.SelectAsync(
            context,
            filtered,
            random: fallbackRandom);

        Assert.NotNull(fallback);
        Assert.Equal(500, fallback.Id);
        Assert.Equal(320, fallbackRandom.Calls);

        // No matching candidate exists even after fallback.
        var empty = await PuzzleSelectionService.SelectAsync(
            context,
            filtered.Where(p => p.Id != 500),
            random: new ControlledRandom(_ => 400));

        Assert.Null(empty);
    }

    [PostgresFact]
    public async Task Small_pool_uses_safe_fallback()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await using var context = database.CreateContext();

        context.Puzzles.AddRange(
            CreatePuzzle(1, 800, false, "fork"),
            CreatePuzzle(2, 1000, true, "fork"));

        await context.SaveChangesAsync();

        var random = new ControlledRandom(_ => 1);

        var result = await PuzzleSelectionService.SelectAsync(
            context,
            context.Puzzles.Where(p => p.IsActive),
            random: random);

        Assert.NotNull(result);
        Assert.Equal(2, result.Id);
        Assert.Equal(0, random.Calls);
    }

    private static Puzzle CreatePuzzle(
        int id,
        int rating,
        bool active,
        string themes)
    {
        return new Puzzle
        {
            Id = id,
            LichessPuzzleId = $"selection-test-{id}",
            Fen = "start",
            Moves = "e2e4 e7e5",
            Rating = rating,
            IsActive = active,
            Themes = themes
        };
    }

    private sealed class ControlledRandom(
        Func<int, long> value) : Random
    {
        public int Calls { get; private set; }

        public override long NextInt64(
            long minValue,
            long maxValue)
        {
            Calls++;

            var result = value(Calls);

            if (result < minValue || result >= maxValue)
            {
                throw new InvalidOperationException(
                    "Controlled random value out of bounds.");
            }

            return result;
        }
    }
}
