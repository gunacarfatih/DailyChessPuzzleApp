using System.Collections.Concurrent;
using System.Data.Common;
using System.Diagnostics.Metrics;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Models.Practice;
using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Services.Practice;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class BackendOptimizationIntegrationTests
{
    [PostgresFact]
    public async Task Expiration_query_returns_earliest_pending_invitation()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await using var context =
            database.CreateContext();

        var users = await SeedUsersAsync(context, 3);

        var now = new DateTime(
            2030, 1, 15,
            12, 0, 0,
            DateTimeKind.Utc);

        var expired = new BattleInvitation
        {
            Id = Guid.NewGuid(),
            SenderId = users[0],
            RecipientId = users[1],
            DurationSeconds = 180,
            MatchType = BattleMatchType.Friendly,
            Status = BattleInvitationStatus.Pending,
            CreatedAtUtc = now.AddMinutes(-1),
            ExpiresAtUtc = now.AddSeconds(-1)
        };

        var future = new BattleInvitation
        {
            Id = Guid.NewGuid(),
            SenderId = users[1],
            RecipientId = users[2],
            DurationSeconds = 180,
            MatchType = BattleMatchType.Friendly,
            Status = BattleInvitationStatus.Pending,
            CreatedAtUtc = now.AddSeconds(-10),
            ExpiresAtUtc = now.AddSeconds(50)
        };

        context.BattleInvitations.AddRange(
            expired,
            future);

        await context.SaveChangesAsync();

        var service =
            new BattleInvitationExpirationService(context);

        Assert.Equal<DateTime?>(
            expired.ExpiresAtUtc,
            await service.GetNextExpirationAsync());

        Assert.Equal(
            1,
            await service.ExpireAsync(now));

        Assert.Equal<DateTime?>(
            future.ExpiresAtUtc,
            await service.GetNextExpirationAsync());

        context.ChangeTracker.Clear();

        var restored = await context.BattleInvitations
            .AsNoTracking()
            .SingleAsync(x => x.Id == expired.Id);

        Assert.Equal(
            BattleInvitationStatus.Expired,
            restored.Status);

        Assert.Equal(1L, restored.Version);

        Assert.Equal<DateTime?>(
            now,
            restored.RespondedAtUtc);

        Assert.Equal(
            1,
            await service.ExpireAsync(
                now.AddMinutes(1)));

        Assert.Null(
            await service.GetNextExpirationAsync());
    }

    [PostgresFact]
    public async Task Empty_invitation_table_has_no_expiration()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await using var context =
            database.CreateContext();

        var service =
            new BattleInvitationExpirationService(context);

        Assert.Null(
            await service.GetNextExpirationAsync());
    }

    [PostgresFact]
    public async Task Puzzle_cache_reports_lookup_and_invalidation_metrics()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        await using var provider =
            CreateProvider(database);

        using var service = CreateCache(provider);

        using var metrics = new MetricProbe();

        var first = await service.GetAsync(puzzleId);

        var second = await service.GetAsync(puzzleId);

        Assert.NotNull(first);
        Assert.Same(first, second);

        service.Invalidate(puzzleId);

        var reloaded = await service.GetAsync(puzzleId);

        Assert.NotNull(reloaded);
        Assert.NotSame(first, reloaded);

        Assert.Null(
            await service.GetAsync(int.MaxValue));

        Assert.Equal(
            1L,
            metrics.GetCount("hits"));

        Assert.Equal(
            3L,
            metrics.GetCount("database_loads"));

        Assert.Equal(
            1L,
            metrics.GetCount("not_found"));

        Assert.Equal(
            1L,
            metrics.GetCount("invalidation_requests"));
    }

    [PostgresFact]
    public async Task Concurrent_cache_request_reports_coalesced_hit()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        var interceptor = new PuzzleQueryGate();

        await using var provider =
            CreateProvider(database, interceptor);

        using var service = CreateCache(provider);

        using var metrics = new MetricProbe();

        var first = service.GetAsync(puzzleId);

        try
        {
            await interceptor.Entered.Task.WaitAsync(
                TimeSpan.FromSeconds(10));

            var second = service.GetAsync(puzzleId);

            interceptor.Release.TrySetResult(true);

            var results = await Task.WhenAll(
                first,
                second);

            Assert.NotNull(results[0]);
            Assert.Same(results[0], results[1]);

            Assert.Equal(
                1L,
                metrics.GetCount("database_loads"));

            Assert.Equal(
                1L,
                metrics.GetCount("coalesced_hits"));
        }
        finally
        {
            interceptor.Release.TrySetResult(true);
        }
    }

    [PostgresFact]
    public async Task Grouped_theme_statistics_are_correct_and_user_isolated()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzleAsync(database);

        await using var context =
            database.CreateContext();

        var users = await SeedUsersAsync(context, 2);

        context.PracticeAttempts.AddRange(
            CreateAttempt(
                users[0], puzzleId,
                "fork Fork pin unknown",
                PracticePuzzleOutcome.Solved,
                correct: 2,
                wrong: 0,
                hints: 0),

            CreateAttempt(
                users[0], puzzleId,
                "fork Fork pin unknown",
                PracticePuzzleOutcome.Solved,
                correct: 3,
                wrong: 1,
                hints: 1),

            CreateAttempt(
                users[0], puzzleId,
                "fork Fork pin unknown",
                PracticePuzzleOutcome.Skipped,
                correct: 1,
                wrong: 1,
                hints: 0),

            CreateAttempt(
                users[0], puzzleId,
                "pin",
                PracticePuzzleOutcome.SolutionRevealed,
                correct: 0,
                wrong: 2,
                hints: 0),

            CreateAttempt(
                users[1], puzzleId,
                "fork",
                PracticePuzzleOutcome.Solved,
                correct: 99,
                wrong: 0,
                hints: 0));

        await context.SaveChangesAsync();

        var service =
            new PracticeThemeStatisticsService(context);

        var result = await service.GetAsync(users[0]);

        Assert.Equal(2, result.Count);

        var fork = Assert.Single(
            result.Where(x => x.Theme == "fork"));

        var pin = Assert.Single(
            result.Where(x => x.Theme == "pin"));

        Assert.Equal(3, fork.Attempts);
        Assert.Equal(2, fork.Solved);
        Assert.Equal(1, fork.Perfect);
        Assert.Equal(66.67, fork.SolveRate);
        Assert.Equal(75.0, fork.Accuracy);

        Assert.Equal(4, pin.Attempts);
        Assert.Equal(2, pin.Solved);
        Assert.Equal(1, pin.Perfect);
        Assert.Equal(50.0, pin.SolveRate);
        Assert.Equal(60.0, pin.Accuracy);

        Assert.Equal("pin", result[0].Theme);

        var otherUser = await service.GetAsync(users[1]);

        Assert.Equal(
            1,
            Assert.Single(otherUser).Attempts);
    }

    [PostgresFact]
    public async Task Theme_statistics_without_attempts_are_empty()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await using var context =
            database.CreateContext();

        var service =
            new PracticeThemeStatisticsService(context);

        Assert.Empty(await service.GetAsync(12345));
    }

    private static async Task<int[]> SeedUsersAsync(
        ApplicationDbContext context,
        int count)
    {
        var users = Enumerable.Range(0, count)
            .Select(index =>
            {
                var suffix =
                    Guid.NewGuid().ToString("N")[..12];

                return new User
                {
                    Username = $"optimization-{suffix}",
                    FirstName = "Optimization",
                    LastName = $"Test{index}",
                    Email = $"{suffix}@example.test",
                    PasswordHash = "test-password-hash",
                    EmailVerified = true,
                    CreatedAtUtc = DateTime.UtcNow
                };
            })
            .ToArray();

        context.Users.AddRange(users);

        await context.SaveChangesAsync();

        return users.Select(x => x.Id).ToArray();
    }

    private static async Task<int> SeedPuzzleAsync(
        PostgresTestDatabase database)
    {
        await using var context =
            database.CreateContext();

        var puzzle = new Puzzle
        {
            LichessPuzzleId = "Ab123",
            Fen = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
            Moves = "e2e4 e7e5",
            Themes = "fork pin",
            Rating = 1200,
            Popularity = 100,
            IsActive = true
        };

        context.Puzzles.Add(puzzle);

        await context.SaveChangesAsync();

        return puzzle.Id;
    }

    private static PracticeAttempt CreateAttempt(
        int userId,
        int puzzleId,
        string themes,
        PracticePuzzleOutcome outcome,
        int correct,
        int wrong,
        int hints)
    {
        var now = DateTime.UtcNow;

        return new PracticeAttempt
        {
            Id = Guid.NewGuid(),
            SessionId = Guid.NewGuid(),
            UserId = userId,
            PuzzleId = puzzleId,
            Rating = 1200,
            Themes = themes,
            Outcome = outcome,
            CorrectMoves = correct,
            WrongMoves = wrong,
            HintCount = hints,
            DurationMilliseconds = 30000,
            StartedAtUtc = now.AddSeconds(-30),
            CompletedAtUtc = now
        };
    }

    private static ServiceProvider CreateProvider(
        PostgresTestDatabase database,
        params IInterceptor[] interceptors)
    {
        var services = new ServiceCollection();

        services.AddDbContext<ApplicationDbContext>(
            options =>
            {
                options.UseNpgsql(
                    database.ConnectionString);

                if (interceptors.Length > 0)
                    options.AddInterceptors(interceptors);
            });

        return services.BuildServiceProvider();
    }

    private static PuzzleCacheService CreateCache(
        IServiceProvider provider)
    {
        return new PuzzleCacheService(
            provider.GetRequiredService<IServiceScopeFactory>(),
            Options.Create(new PuzzleCacheSettings()),
            NullLogger<PuzzleCacheService>.Instance);
    }

    private sealed class MetricProbe : IDisposable
    {
        private readonly ConcurrentDictionary<string, long>
            _counts = new();

        private readonly MeterListener _listener = new();

        public MetricProbe()
        {
            _listener.InstrumentPublished =
                (instrument, listener) =>
                {
                    if (instrument.Meter.Name ==
                        "Checkrix.PuzzleCache")
                    {
                        listener.EnableMeasurementEvents(
                            instrument);
                    }
                };

            _listener.SetMeasurementEventCallback<long>(
                (instrument, measurement, tags, state) =>
                {
                    _counts.AddOrUpdate(
                        instrument.Name,
                        measurement,
                        (_, current) =>
                            current + measurement);
                });

            _listener.Start();
        }

        public long GetCount(string name)
        {
            return _counts.TryGetValue(
                $"checkrix.puzzle_cache.{name}",
                out var count)
                ? count
                : 0;
        }

        public void Dispose()
        {
            _listener.Dispose();
        }
    }

    private sealed class PuzzleQueryGate
        : DbCommandInterceptor
    {
        public TaskCompletionSource<bool> Entered { get; } =
            new(TaskCreationOptions.RunContinuationsAsynchronously);

        public TaskCompletionSource<bool> Release { get; } =
            new(TaskCreationOptions.RunContinuationsAsynchronously);

        public override async ValueTask<
            InterceptionResult<DbDataReader>>
            ReaderExecutingAsync(
                DbCommand command,
                CommandEventData eventData,
                InterceptionResult<DbDataReader> result,
                CancellationToken cancellationToken = default)
        {
            if (command.CommandText.Contains(
                "\"Puzzles\"",
                StringComparison.Ordinal))
            {
                Entered.TrySetResult(true);

                await Release.Task.WaitAsync(
                    cancellationToken);
            }

            return result;
        }
    }
}
