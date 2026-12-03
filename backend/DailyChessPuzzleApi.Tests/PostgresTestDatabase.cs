
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using Microsoft.EntityFrameworkCore.Storage;
using Npgsql;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[CollectionDefinition(
    "Postgres integration",
    DisableParallelization = true)]
public sealed class PostgresIntegrationCollection
{
}

public sealed class PostgresFactAttribute : FactAttribute
{
    public PostgresFactAttribute()
    {
        if (string.IsNullOrWhiteSpace(
                Environment.GetEnvironmentVariable(
                    "DCP_TEST_POSTGRES")))
        {
            Skip = "Set DCP_TEST_POSTGRES to a disposable PostgreSQL test database to run integration tests.";
        }
    }
}

internal sealed class PostgresTestDatabase : IAsyncDisposable
{
    private readonly string _adminConnectionString;
    private readonly string _schema;
    private readonly string _connectionString;

    private readonly SemaphoreSlim _disposeLock = new(1, 1);

    private bool _disposed;

    public string ConnectionString => _connectionString;

    private PostgresTestDatabase(
        string adminConnectionString,
        string schema,
        string connectionString)
    {
        _adminConnectionString = adminConnectionString;
        _schema = schema;
        _connectionString = connectionString;
    }

    public static Task<PostgresTestDatabase> CreateAsync()
    {
        return CreateInternalAsync(
            useMigrations: false,
            targetMigration: null);
    }

    public static Task<PostgresTestDatabase> CreateMigratedAsync(
        string? targetMigration = null)
    {
        return CreateInternalAsync(
            useMigrations: true,
            targetMigration: targetMigration);
    }

    private static async Task<PostgresTestDatabase> CreateInternalAsync(
        bool useMigrations,
        string? targetMigration)
    {
        var configuredConnection =
            Environment.GetEnvironmentVariable(
                "DCP_TEST_POSTGRES");

        if (string.IsNullOrWhiteSpace(configuredConnection))
        {
            throw new InvalidOperationException(
                "PostgresFact must skip this test when DCP_TEST_POSTGRES is unset.");
        }

        var schema = $"dcp_test_{Guid.NewGuid():N}";

        var adminBuilder =
            new NpgsqlConnectionStringBuilder(
                configuredConnection);

        var testBuilder =
            new NpgsqlConnectionStringBuilder(
                adminBuilder.ConnectionString)
            {
                SearchPath = schema,
                Pooling = true,
                MinPoolSize = 0,
                MaxPoolSize = 20
            };

        var database = new PostgresTestDatabase(
            adminBuilder.ConnectionString,
            schema,
            testBuilder.ConnectionString);

        await using (
            var adminConnection =
                new NpgsqlConnection(
                    adminBuilder.ConnectionString))
        {
            await adminConnection.OpenAsync();

            await using var createSchema =
                new NpgsqlCommand(
                    $"CREATE SCHEMA \"{schema}\"",
                    adminConnection);

            await createSchema.ExecuteNonQueryAsync();
        }

        try
        {
            if (useMigrations)
            {
                await database.MigrateAsync(targetMigration);
            }
            else
            {
                await using var context =
                    database.CreateContext();

                var databaseCreator =
                    context.GetService<IRelationalDatabaseCreator>();

                await databaseCreator.CreateTablesAsync();
            }

            return database;
        }
        catch
        {
            await database.DisposeAsync();
            throw;
        }
    }

    public async Task MigrateAsync(
        string? targetMigration = null,
        CancellationToken cancellationToken = default)
    {
        await using var context = CreateContext();

        var migrator =
            context.GetService<IMigrator>();

        await migrator.MigrateAsync(
            targetMigration,
            cancellationToken);
    }

    public ApplicationDbContext CreateContext(
        params IInterceptor[] interceptors)
    {
        ObjectDisposedException.ThrowIf(
            _disposed,
            this);

        var builder =
            new DbContextOptionsBuilder<ApplicationDbContext>()
                .UseNpgsql(_connectionString);

        if (interceptors.Length > 0)
        {
            builder.AddInterceptors(interceptors);
        }

        return new ApplicationDbContext(builder.Options);
    }

    public async Task SeedDailyPuzzleAsync(
        PuzzleAudience audience)
    {
        await using var context = CreateContext();

        var puzzle = new Puzzle
        {
            LichessPuzzleId = $"daily-{audience}",
            Fen = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
            Moves = "e2e4 e7e5",
            Rating = 1200,
            Popularity = 100,
            Themes = "opening",
            IsActive = true
        };

        context.Puzzles.Add(puzzle);

        context.DailyPuzzles.Add(new DailyPuzzle
        {
            Puzzle = puzzle,
            PuzzleDate = DateOnly.FromDateTime(
                DateTime.UtcNow),
            Audience = audience
        });

        await context.SaveChangesAsync();
    }

    public async ValueTask DisposeAsync()
    {
        await _disposeLock.WaitAsync();

        try
        {
            if (_disposed)
            {
                return;
            }

            using (var testConnection =
                   new NpgsqlConnection(_connectionString))
            {
                NpgsqlConnection.ClearPool(testConnection);
            }

            await using var adminConnection =
                new NpgsqlConnection(
                    _adminConnectionString);

            await adminConnection.OpenAsync();

            await using var dropSchema =
                new NpgsqlCommand(
                    $"DROP SCHEMA IF EXISTS \"{_schema}\" CASCADE",
                    adminConnection);

            await dropSchema.ExecuteNonQueryAsync();

            _disposed = true;
        }
        finally
        {
            _disposeLock.Release();
        }
    }
}
