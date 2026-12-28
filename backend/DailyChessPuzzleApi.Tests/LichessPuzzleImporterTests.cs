extern alias importer;

using System.Text;
using Microsoft.EntityFrameworkCore;
using Xunit;
using ZstdSharp;
using PuzzleImporter = importer::DailyChessPuzzle.DataImporter.Import.LichessPuzzleImporter;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class LichessPuzzleImporterTests
{
    [PostgresFact]
    public async Task Import_ignores_invalid_ratings_and_duplicates_across_files()
    {
        await using var db = await PostgresTestDatabase.CreateAsync();
        await using var context = db.CreateContext();
        var import = new PuzzleImporter(context);
        var path = Path.GetTempFileName();
        try
        {
            const string csv = """
                PuzzleId,FEN,Moves,Rating,Popularity,Themes
                Ab123,rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1,e2e4 e7e5,1200,5,"pin,opening"
                Ab123,rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1,e2e4 e7e5,2000,50,duplicate
                Bc234,rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1,e2e4 e7e5,invalid,6,ignored
                """;
            using var compressor = new Compressor();
            await File.WriteAllBytesAsync(path, compressor.Wrap(Encoding.UTF8.GetBytes(csv)).ToArray());
            await import.ImportAsync(path);
            await import.ImportAsync(path);
            var only = await context.Puzzles.AsNoTracking().SingleAsync();
            Assert.Equal("Ab123", only.LichessPuzzleId);
            Assert.Equal("pin,opening", only.Themes);
            Assert.Equal(1200, only.Rating);
            Assert.True(only.IsActive);
        }
        finally
        {
            File.Delete(path);
        }
    }
}
