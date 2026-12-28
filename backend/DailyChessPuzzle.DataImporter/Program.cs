using System.Globalization;
using System.Text;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzle.DataImporter.Import;
using Microsoft.EntityFrameworkCore;

Console.OutputEncoding = new UTF8Encoding(false);

const string defaultFilePath = "/data/lichess_db_puzzle.csv.zst";
const int defaultTargetCount = 100_000;

if (args.Length == 1 &&
    args[0] is "--help" or "-h")
{
    Console.WriteLine(
        "Usage: DailyChessPuzzle.DataImporter [filePath] [targetCount]");

    Console.WriteLine(
        $"Default file: {defaultFilePath}");

    Console.WriteLine(
        $"Default target: {defaultTargetCount}");

    return 0;
}

if (args.Length > 2)
{
    Console.Error.WriteLine(
        "Invalid arguments. Use --help.");

    return 1;
}

var filePath = args.Length >= 1
    ? args[0]
    : defaultFilePath;

var targetCount = defaultTargetCount;

if (args.Length == 2 &&
    (!int.TryParse(
        args[1],
        NumberStyles.Integer,
        CultureInfo.InvariantCulture,
        out targetCount) ||
     targetCount <= 0))
{
    Console.Error.WriteLine(
        "Target count must be a positive integer.");

    return 1;
}

var connectionString =
    Environment.GetEnvironmentVariable(
        "ConnectionStrings__DefaultConnection");

if (string.IsNullOrWhiteSpace(connectionString))
{
    Console.Error.WriteLine(
        "DefaultConnection environment variable is missing.");

    return 1;
}

using var cancellation = new CancellationTokenSource();

ConsoleCancelEventHandler cancelHandler = (_, eventArgs) =>
{
    eventArgs.Cancel = true;
    cancellation.Cancel();
};

Console.CancelKeyPress += cancelHandler;

try
{
    var options =
        new DbContextOptionsBuilder<ApplicationDbContext>()
            .UseNpgsql(connectionString)
            .Options;

    await using var context =
        new ApplicationDbContext(options);

    Console.WriteLine("Lichess puzzle import started.");
    Console.WriteLine($"Source: {filePath}");
    Console.WriteLine($"Target total: {targetCount:N0}");

    var importer = new LichessPuzzleImporter(context);

    var result = await importer.ImportAsync(
        filePath,
        targetCount,
        cancellation.Token);

    if (!result.TargetReached)
    {
        Console.Error.WriteLine(
            "Source exhausted before target count was reached.");

        return 2;
    }

    return 0;
}
catch (OperationCanceledException)
    when (cancellation.IsCancellationRequested)
{
    Console.Error.WriteLine(
        "Import cancelled. Completed batches were preserved.");

    return 130;
}
finally
{
    Console.CancelKeyPress -= cancelHandler;
}
