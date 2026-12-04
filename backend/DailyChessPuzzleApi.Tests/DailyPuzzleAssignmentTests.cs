using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class DailyPuzzleAssignmentTests
{
    [PostgresFact]
    public async Task Assigns_one_unused_active_puzzle_per_audience_and_day_even_on_retry()
    {
        await using var db = await PostgresTestDatabase.CreateAsync();
        await using var context = db.CreateContext();
        var date = new DateOnly(2028, 2, 28);
        var puzzles = Enumerable.Range(1, 5).Select(i => new Puzzle
        {
            LichessPuzzleId = $"selection-{i}", IsActive = i != 5,
            Rating = 1200, Moves = "e2e4 e7e5", Fen = "start", Themes = "opening"
        }).ToArray();
        context.Puzzles.AddRange(puzzles);
        await context.SaveChangesAsync();
        var service = new DailyPuzzleService(context, NullLogger<DailyPuzzleService>.Instance);
        await service.AssignDailyPuzzleAsync(date);
        var first = await context.DailyPuzzles.AsNoTracking().OrderBy(p => p.Audience).ToListAsync();
        Assert.Equal(2, first.Count);
        Assert.Equal(2, first.Select(p => p.Audience).Distinct().Count());
        await service.AssignDailyPuzzleAsync(date);
        await service.AssignDailyPuzzleAsync(date.AddDays(1));
        var all = await context.DailyPuzzles.AsNoTracking().ToListAsync();
        Assert.Equal(4, all.Count);
        Assert.Equal(4, all.Select(p => p.PuzzleId).Distinct().Count());
        Assert.DoesNotContain(all, p => p.PuzzleId == puzzles[4].Id);
        Assert.All(first, old => Assert.Contains(all, p => p.Id == old.Id && p.PuzzleId == old.PuzzleId));
    }

    [PostgresFact]
    public async Task Empty_pool_reports_failure_and_does_not_create_assignments()
    {
        await using var db = await PostgresTestDatabase.CreateAsync();
        await using var context = db.CreateContext();
        var service = new DailyPuzzleService(context, NullLogger<DailyPuzzleService>.Instance);
        await Assert.ThrowsAsync<InvalidOperationException>(() => service.AssignDailyPuzzleAsync(new DateOnly(2028, 2, 29)));
        Assert.Empty(await context.DailyPuzzles.ToListAsync());
    }
}
