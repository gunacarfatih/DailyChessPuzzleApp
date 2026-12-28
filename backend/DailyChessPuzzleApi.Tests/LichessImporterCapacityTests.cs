extern alias importer;

using System.Text;
using Microsoft.EntityFrameworkCore;
using Xunit;
using ZstdSharp;
using PuzzleImporter = importer::DailyChessPuzzle.DataImporter.Import.LichessPuzzleImporter;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class LichessImporterCapacityTests
{
    private const string Fen =
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1";

    [PostgresFact]
    public async Task Import_does_not_exceed_target_at_batch_boundary()
    {
        await using var db =
            await PostgresTestDatabase.CreateAsync();

        await using var context = db.CreateContext();

        using var archive = new TestArchive(
            Enumerable.Range(1, 510).Select(i => Row(i)));

        var importer = new PuzzleImporter(context);

        var result = await importer.ImportAsync(
            archive.Path,
            503);

        Assert.True(result.TargetReached);
        Assert.Equal(503, result.FinalCount);
        Assert.Equal(503, result.ImportedCount);

        Assert.Equal(
            503,
            await context.Puzzles.CountAsync());
    }

    [PostgresFact]
    public async Task Existing_puzzles_do_not_consume_remaining_capacity()
    {
        await using var db =
            await PostgresTestDatabase.CreateAsync();

        await using var context = db.CreateContext();

        using var archive = new TestArchive(
            Enumerable.Range(1, 6).Select(i => Row(i)));

        var importer = new PuzzleImporter(context);

        var first = await importer.ImportAsync(
            archive.Path,
            2);

        var original = await context.Puzzles
            .AsNoTracking()
            .ToListAsync();

        var second = await importer.ImportAsync(
            archive.Path,
            5);

        Assert.Equal(2, first.ImportedCount);
        Assert.Equal(2, second.InitialCount);
        Assert.Equal(3, second.ImportedCount);
        Assert.Equal(5, second.FinalCount);

        var current = await context.Puzzles
            .AsNoTracking()
            .ToListAsync();

        Assert.All(
            original,
            old => Assert.Contains(
                current,
                item =>
                    item.Id == old.Id &&
                    item.LichessPuzzleId == old.LichessPuzzleId &&
                    item.Fen == old.Fen &&
                    item.Rating == old.Rating));
    }

    [PostgresFact]
    public async Task Duplicate_rows_do_not_stop_import_prematurely()
    {
        await using var db =
            await PostgresTestDatabase.CreateAsync();

        await using var context = db.CreateContext();

        var rows = Enumerable.Repeat(Row(1), 500)
            .Concat(new[] { Row(2), Row(3) });

        using var archive = new TestArchive(rows);

        var importer = new PuzzleImporter(context);

        var result = await importer.ImportAsync(
            archive.Path,
            3);

        Assert.True(result.TargetReached);
        Assert.Equal(3, result.ImportedCount);
        Assert.Equal(499L, result.NotInsertedCount);
        Assert.Equal(502L, result.ScannedCount);

        Assert.Equal(
            3,
            await context.Puzzles.CountAsync());
    }

    [PostgresFact]
    public async Task Reached_target_returns_without_reading_archive()
    {
        await using var db =
            await PostgresTestDatabase.CreateAsync();

        await using var context = db.CreateContext();

        using var archive = new TestArchive(
            new[] { Row(1), Row(2) });

        var importer = new PuzzleImporter(context);

        await importer.ImportAsync(archive.Path, 2);

        var missingFile = System.IO.Path.Combine(
            System.IO.Path.GetTempPath(),
            $"{Guid.NewGuid():N}.zst");

        var result = await importer.ImportAsync(
            missingFile,
            1);

        Assert.True(result.TargetReached);
        Assert.Equal(2, result.InitialCount);
        Assert.Equal(2, result.FinalCount);
        Assert.Equal(0, result.ImportedCount);
        Assert.Equal(0L, result.ScannedCount);
    }

    [PostgresFact]
    public async Task Invalid_rows_are_skipped_but_low_ratings_remain_valid()
    {
        await using var db =
            await PostgresTestDatabase.CreateAsync();

        await using var context = db.CreateContext();

        using var archive = new TestArchive(new[]
        {
            Row(1, rating: 399),
            Row(2, fen: "invalid"),
            Row(3, moves: "e2e4"),
            Row(4, rating: 0),
            Row(5, moves: "e9e4 e7e5"),
            Row(6)
        });

        var importer = new PuzzleImporter(context);

        var result = await importer.ImportAsync(
            archive.Path,
            10);

        Assert.False(result.TargetReached);
        Assert.Equal(2, result.ImportedCount);
        Assert.Equal(4L, result.InvalidCount);

        var puzzles = await context.Puzzles
            .AsNoTracking()
            .ToListAsync();

        Assert.Contains(
            puzzles,
            puzzle => puzzle.Rating == 399);
    }

    [PostgresFact]
    public async Task Concurrent_imports_respect_same_target()
    {
        await using var db =
            await PostgresTestDatabase.CreateAsync();

        using var archive = new TestArchive(
            Enumerable.Range(1, 504).Select(i => Row(i)));

        await using var firstContext = db.CreateContext();
        await using var secondContext = db.CreateContext();

        var firstImporter =
            new PuzzleImporter(firstContext);

        var secondImporter =
            new PuzzleImporter(secondContext);

        using var cancellation =
            new CancellationTokenSource(
                TimeSpan.FromSeconds(60));

        var results = await Task.WhenAll(
            firstImporter.ImportAsync(
                archive.Path,
                501,
                cancellation.Token),
            secondImporter.ImportAsync(
                archive.Path,
                501,
                cancellation.Token));

        await using var verification = db.CreateContext();

        Assert.Equal(
            501,
            await verification.Puzzles.CountAsync());

        Assert.Equal(
            501,
            results.Sum(x => x.ImportedCount));

        Assert.Equal(
            501,
            await verification.Puzzles
                .Select(x => x.LichessPuzzleId)
                .Distinct()
                .CountAsync());

        Assert.All(
            results,
            result => Assert.True(result.TargetReached));
    }

    private static string Row(
        int id,
        int rating = 1200,
        string? fen = null,
        string moves = "e2e4 e7e5")
    {
        return $"P{id:D4},{fen ?? Fen},{moves},{rating},5,opening";
    }

    private sealed class TestArchive : IDisposable
    {
        public string Path { get; } =
            System.IO.Path.GetTempFileName();

        public TestArchive(IEnumerable<string> rows)
        {
            var csv =
                "PuzzleId,FEN,Moves,Rating,Popularity,Themes\n" +
                string.Join("\n", rows);

            using var compressor = new Compressor();

            File.WriteAllBytes(
                Path,
                compressor.Wrap(
                    Encoding.UTF8.GetBytes(csv))
                    .ToArray());
        }

        public void Dispose()
        {
            File.Delete(Path);
        }
    }
}
