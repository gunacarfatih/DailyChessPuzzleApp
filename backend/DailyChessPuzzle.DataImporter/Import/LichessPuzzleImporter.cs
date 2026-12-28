using System.Globalization;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.VisualBasic.FileIO;
using ZstdSharp;

namespace DailyChessPuzzle.DataImporter.Import
{
    public sealed record LichessImportResult(
        int TargetCount,
        int InitialCount,
        int FinalCount,
        int ImportedCount,
        long ScannedCount,
        long InvalidCount,
        long NotInsertedCount)
    {
        public bool TargetReached =>
            FinalCount >= TargetCount;
    }

    public class LichessPuzzleImporter
    {
        private const int BatchSize = 500;

        private readonly ApplicationDbContext _context;

        public LichessPuzzleImporter(
            ApplicationDbContext context)
        {
            _context = context;
        }

        public async Task<LichessImportResult> ImportAsync(
            string filePath,
            int maxRecords = 100_000,
            CancellationToken cancellationToken = default)
        {
            ArgumentException.ThrowIfNullOrWhiteSpace(filePath);

            if (maxRecords <= 0)
                throw new ArgumentOutOfRangeException(
                    nameof(maxRecords));

            cancellationToken.ThrowIfCancellationRequested();

            var initialCount =
                await _context.Puzzles.CountAsync(
                    cancellationToken);

            var currentCount = initialCount;
            var importedCount = 0;
            long scannedCount = 0;
            long invalidCount = 0;
            long notInsertedCount = 0;

            Console.WriteLine(
                $"Existing puzzles: {initialCount:N0}");

            if (initialCount >= maxRecords)
            {
                Console.WriteLine(
                    "Target already reached. No changes made.");

                return new LichessImportResult(
                    maxRecords,
                    initialCount,
                    initialCount,
                    0,
                    0,
                    0,
                    0);
            }

            if (!File.Exists(filePath))
            {
                throw new FileNotFoundException(
                    "Lichess source file not found.",
                    filePath);
            }

            using var fileStream = File.OpenRead(filePath);

            using var decompressionStream =
                new DecompressionStream(fileStream);

            using var reader =
                new StreamReader(decompressionStream);

            using var csv = new TextFieldParser(reader);

            csv.TextFieldType = FieldType.Delimited;
            csv.SetDelimiters(",");
            csv.HasFieldsEnclosedInQuotes = true;

            var headers = csv.ReadFields()
                ?? throw new InvalidOperationException(
                    "CSV header is missing.");

            var puzzleIdIndex =
                Array.IndexOf(headers, "PuzzleId");

            var fenIndex =
                Array.IndexOf(headers, "FEN");

            var movesIndex =
                Array.IndexOf(headers, "Moves");

            var ratingIndex =
                Array.IndexOf(headers, "Rating");

            var popularityIndex =
                Array.IndexOf(headers, "Popularity");

            var themesIndex =
                Array.IndexOf(headers, "Themes");

            var requiredIndices = new[]
            {
                puzzleIdIndex,
                fenIndex,
                movesIndex,
                ratingIndex,
                popularityIndex,
                themesIndex
            };

            if (requiredIndices.Any(index => index < 0))
            {
                throw new InvalidOperationException(
                    "Required CSV columns are missing.");
            }

            var requiredMaxIndex =
                requiredIndices.Max();

            var batch =
                new List<LichessPuzzleCsvRow>(BatchSize);

            while (currentCount < maxRecords &&
                   !csv.EndOfData)
            {
                cancellationToken
                    .ThrowIfCancellationRequested();

                string[]? fields;

                try
                {
                    fields = csv.ReadFields();
                    scannedCount++;
                }
                catch (MalformedLineException)
                {
                    scannedCount++;
                    invalidCount++;
                    continue;
                }

                if (fields is null ||
                    fields.Length <= requiredMaxIndex ||
                    string.IsNullOrWhiteSpace(
                        fields[puzzleIdIndex]) ||
                    string.IsNullOrWhiteSpace(
                        fields[fenIndex]) ||
                    string.IsNullOrWhiteSpace(
                        fields[movesIndex]) ||
                    !int.TryParse(
                        fields[ratingIndex],
                        NumberStyles.Integer,
                        CultureInfo.InvariantCulture,
                        out var rating) ||
                    rating <= 0 ||
                    !int.TryParse(
                        fields[popularityIndex],
                        NumberStyles.Integer,
                        CultureInfo.InvariantCulture,
                        out var popularity))
                {
                    invalidCount++;
                    continue;
                }

                var row = new LichessPuzzleCsvRow
                {
                    PuzzleId =
                        fields[puzzleIdIndex].Trim(),

                    FEN = fields[fenIndex].Trim(),

                    Moves = fields[movesIndex].Trim(),

                    Rating = rating,

                    Popularity = popularity,

                    Themes = fields[themesIndex].Trim()
                };

                if (!LichessPuzzleValidator.TryValidateAndNormalize(row))
                {
                    invalidCount++;
                    continue;
                }

                batch.Add(row);

                if (batch.Count < BatchSize)
                    continue;

                var result = await SaveBatchAsync(
                    batch,
                    maxRecords,
                    cancellationToken);

                currentCount = result.TotalCount;
                importedCount += result.ImportedCount;
                notInsertedCount +=
                    batch.Count - result.ImportedCount;

                batch.Clear();

                Console.WriteLine(
                    $"Scanned: {scannedCount:N0} | " +
                    $"Inserted: {importedCount:N0} | " +
                    $"Total: {currentCount:N0}/{maxRecords:N0}");
            }

            if (batch.Count > 0 &&
                currentCount < maxRecords)
            {
                var result = await SaveBatchAsync(
                    batch,
                    maxRecords,
                    cancellationToken);

                importedCount += result.ImportedCount;

                notInsertedCount +=
                    batch.Count - result.ImportedCount;
            }

            var finalCount =
                await _context.Puzzles.CountAsync(
                    cancellationToken);

            var importResult = new LichessImportResult(
                maxRecords,
                initialCount,
                finalCount,
                importedCount,
                scannedCount,
                invalidCount,
                notInsertedCount);

            Console.WriteLine();
            Console.WriteLine("========== IMPORT RESULT ==========");
            Console.WriteLine($"Initial: {initialCount:N0}");
            Console.WriteLine($"Target: {maxRecords:N0}");
            Console.WriteLine($"Final: {finalCount:N0}");
            Console.WriteLine($"Scanned: {scannedCount:N0}");
            Console.WriteLine($"Inserted: {importedCount:N0}");
            Console.WriteLine($"Invalid: {invalidCount:N0}");
            Console.WriteLine($"Not inserted: {notInsertedCount:N0}");
            Console.WriteLine($"Target reached: {importResult.TargetReached}");

            return importResult;
        }

        private async Task<(int ImportedCount, int TotalCount)>
            SaveBatchAsync(
                List<LichessPuzzleCsvRow> batch,
                int targetCount,
                CancellationToken cancellationToken)
        {
            await using var transaction =
                await _context.Database
                    .BeginTransactionAsync(
                        cancellationToken);

            // Serialize puzzle writes during each short batch.
            // Ordinary SELECT queries remain available.
            await _context.Database.ExecuteSqlRawAsync(
                """
                LOCK TABLE "Puzzles"
                IN SHARE ROW EXCLUSIVE MODE
                """,
                cancellationToken);

            var currentCount =
                await _context.Puzzles.CountAsync(
                    cancellationToken);

            var remaining =
                Math.Max(0, targetCount - currentCount);

            if (remaining == 0)
            {
                await transaction.CommitAsync(
                    cancellationToken);

                return (0, currentCount);
            }

            var uniqueBatch = batch
                .GroupBy(
                    x => x.PuzzleId,
                    StringComparer.Ordinal)
                .Select(group => group.First())
                .ToList();

            var candidateIds = uniqueBatch
                .Select(x => x.PuzzleId)
                .ToArray();

            var existingIds =
                await _context.Puzzles
                    .AsNoTracking()
                    .Where(p =>
                        candidateIds.Contains(
                            p.LichessPuzzleId))
                    .Select(p => p.LichessPuzzleId)
                    .ToListAsync(cancellationToken);

            var existingSet = existingIds
                .ToHashSet(StringComparer.Ordinal);

            var newPuzzles = uniqueBatch
                .Where(x =>
                    !existingSet.Contains(x.PuzzleId))
                .Take(remaining)
                .Select(x => new Puzzle
                {
                    LichessPuzzleId = x.PuzzleId,
                    Fen = x.FEN,
                    Moves = x.Moves,
                    Rating = x.Rating,
                    Popularity = x.Popularity,
                    Themes = x.Themes,
                    IsActive = true
                })
                .ToList();

            if (newPuzzles.Count > 0)
            {
                await _context.Puzzles.AddRangeAsync(
                    newPuzzles,
                    cancellationToken);

                await _context.SaveChangesAsync(
                    cancellationToken);
            }

            await transaction.CommitAsync(
                cancellationToken);

            foreach (var puzzle in newPuzzles)
            {
                _context.Entry(puzzle).State =
                    EntityState.Detached;
            }

            return (
                newPuzzles.Count,
                currentCount + newPuzzles.Count);
        }
    }
}
