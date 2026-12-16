using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Rush;
using DailyChessPuzzleApi.Services.Rush;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class RushPostgresIntegrationTests
{
    private static async Task<int> SeedUserAsync(
        ApplicationDbContext context,
        string suffix,
        string country = "TR")
    {
        var user = new User
        {
            Username = $"rush-{suffix}",
            FirstName = "Rush",
            LastName = "Test",
            Email = $"rush-{suffix}@example.test",
            EmailVerified = true,
            CountryCode = country,
            CreatedAtUtc = DateTime.UtcNow
        };

        context.Users.Add(user);
        await context.SaveChangesAsync();

        return user.Id;
    }

    private static RushResult Result(
        int userId,
        int score,
        int duration = 180,
        string country = "TR",
        DateOnly? date = null)
    {
        var playedOn = date ??
            DateOnly.FromDateTime(DateTime.UtcNow);

        var started = playedOn.ToDateTime(
            new TimeOnly(10, 0),
            DateTimeKind.Utc);

        return new RushResult
        {
            SessionId = Guid.NewGuid(),
            UserId = userId,
            CountryCode = country,
            DurationSeconds = duration,
            Score = score,
            WrongMoves = 0,
            CompletionReason = RushSessionStatus.TimeExpired,
            StartedAtUtc = started,
            CompletedAtUtc = started.AddSeconds(duration),
            PlayedOn = playedOn
        };
    }

    [PostgresFact]
    public async Task Result_is_persisted()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();

        var userId = await SeedUserAsync(context, "persist");
        var result = Result(userId, 15);

        context.RushResults.Add(result);
        await context.SaveChangesAsync();

        context.ChangeTracker.Clear();

        var restored = await context.RushResults
            .SingleAsync(x => x.SessionId == result.SessionId);

        Assert.Equal(userId, restored.UserId);
        Assert.Equal(15, restored.Score);
        Assert.Equal(180, restored.DurationSeconds);
        Assert.Equal("TR", restored.CountryCode);
    }

    [PostgresFact]
    public async Task Duplicate_session_result_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();

        var userId = await SeedUserAsync(context, "duplicate");
        var first = Result(userId, 10);

        context.RushResults.Add(first);
        await context.SaveChangesAsync();

        context.ChangeTracker.Clear();

        var duplicate = Result(userId, 20);
        duplicate.SessionId = first.SessionId;

        context.RushResults.Add(duplicate);

        await Assert.ThrowsAsync<DbUpdateException>(
            () => context.SaveChangesAsync());

        context.ChangeTracker.Clear();

        Assert.Equal(1, await context.RushResults.CountAsync());
    }

    [PostgresFact]
    public async Task Result_requires_existing_user()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();

        context.RushResults.Add(Result(int.MaxValue, 10));

        await Assert.ThrowsAsync<DbUpdateException>(
            () => context.SaveChangesAsync());
    }

    [PostgresFact]
    public async Task User_deletion_cascades_to_rush_results()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();

        var first = await SeedUserAsync(context, "delete");
        var second = await SeedUserAsync(context, "keep");

        context.RushResults.AddRange(
            Result(first, 10),
            Result(first, 20),
            Result(second, 30));

        await context.SaveChangesAsync();

        context.ChangeTracker.Clear();

        var user = await context.Users.SingleAsync(
            x => x.Id == first);

        context.Users.Remove(user);
        await context.SaveChangesAsync();

        Assert.False(await context.RushResults
            .AnyAsync(x => x.UserId == first));

        Assert.True(await context.RushResults
            .AnyAsync(x => x.UserId == second));
    }

    [PostgresFact]
    public async Task Leaderboard_uses_best_score_not_total()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        await using var context = database.CreateContext();

        var first = await SeedUserAsync(context, "best-a");
        var second = await SeedUserAsync(context, "best-b");

        context.RushResults.AddRange(
            Result(first, 10),
            Result(first, 15),
            Result(first, 20),
            Result(second, 25));

        await context.SaveChangesAsync();

        await using var scope =
            factory.Services.CreateAsyncScope();

        var service = scope.ServiceProvider
            .GetRequiredService<RushLeaderboardService>();

        var response = await service.GetAsync(
            180, "alltime", null, first, 50);

        Assert.Equal(2, response.Entries.Count);
        Assert.Equal(25, response.Entries[0].Score);
        Assert.Equal(20, response.Entries[1].Score);

        Assert.NotNull(response.CurrentUser);
        Assert.Equal(20, response.CurrentUser.Score);
        Assert.Equal(2, response.CurrentUser.Rank);
    }

    [PostgresFact]
    public async Task Durations_have_independent_leaderboards()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        await using var context = database.CreateContext();

        var user = await SeedUserAsync(context, "duration");

        context.RushResults.AddRange(
            Result(user, 10, 180),
            Result(user, 30, 300));

        await context.SaveChangesAsync();

        await using var scope =
            factory.Services.CreateAsyncScope();

        var service = scope.ServiceProvider
            .GetRequiredService<RushLeaderboardService>();

        var shortGame = await service.GetAsync(
            180, "alltime", null, user, 50);

        var longGame = await service.GetAsync(
            300, "alltime", null, user, 50);

        Assert.Equal(10, Assert.Single(shortGame.Entries).Score);
        Assert.Equal(30, Assert.Single(longGame.Entries).Score);
    }

    [PostgresFact]
    public async Task Country_filter_is_applied()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        await using var context = database.CreateContext();

        var turkish = await SeedUserAsync(context, "tr", "TR");
        var german = await SeedUserAsync(context, "de", "DE");

        context.RushResults.AddRange(
            Result(turkish, 10, country: "TR"),
            Result(german, 20, country: "DE"));

        await context.SaveChangesAsync();

        await using var scope =
            factory.Services.CreateAsyncScope();

        var service = scope.ServiceProvider
            .GetRequiredService<RushLeaderboardService>();

        var response = await service.GetAsync(
            180, "alltime", "tr", null, 50);

        var entry = Assert.Single(response.Entries);

        Assert.Equal(10, entry.Score);
        Assert.Equal("TR", entry.CountryCode);
    }

    [PostgresFact]
    public async Task Daily_leaderboard_excludes_previous_days()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        await using var context = database.CreateContext();

        var user = await SeedUserAsync(context, "daily");
        var today = DateOnly.FromDateTime(DateTime.UtcNow);

        context.RushResults.AddRange(
            Result(user, 50, date: today.AddDays(-1)),
            Result(user, 10, date: today));

        await context.SaveChangesAsync();

        await using var scope =
            factory.Services.CreateAsyncScope();

        var service = scope.ServiceProvider
            .GetRequiredService<RushLeaderboardService>();

        var response = await service.GetAsync(
            180, "daily", null, user, 50);

        Assert.Equal(10, Assert.Single(response.Entries).Score);
    }

    [PostgresFact]
    public async Task Equal_scores_receive_equal_rank()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        await using var context = database.CreateContext();

        var a = await SeedUserAsync(context, "tie-a");
        var b = await SeedUserAsync(context, "tie-b");
        var c = await SeedUserAsync(context, "tie-c");

        context.RushResults.AddRange(
            Result(a, 20),
            Result(b, 20),
            Result(c, 10));

        await context.SaveChangesAsync();

        await using var scope =
            factory.Services.CreateAsyncScope();

        var service = scope.ServiceProvider
            .GetRequiredService<RushLeaderboardService>();

        var response = await service.GetAsync(
            180, "alltime", null, null, 50);

        Assert.Equal(
            new[] { 1, 1, 3 },
            response.Entries.Select(x => x.Rank).ToArray());
    }

    [PostgresFact]
    public async Task New_high_score_is_visible_without_outbox_processing()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        await using var context = database.CreateContext();

        var a = await SeedUserAsync(context, "fresh-a");
        var b = await SeedUserAsync(context, "fresh-b");

        context.RushResults.Add(Result(a, 10));
        await context.SaveChangesAsync();

        await using var scope =
            factory.Services.CreateAsyncScope();

        var service = scope.ServiceProvider
            .GetRequiredService<RushLeaderboardService>();

        var before = await service.GetAsync(
            180, "alltime", null, null, 1);

        Assert.Equal(10, Assert.Single(before.Entries).Score);

        context.RushResults.Add(Result(b, 50));
        await context.SaveChangesAsync();

        var after = await service.GetAsync(
            180, "alltime", null, null, 1);

        Assert.Equal(50, Assert.Single(after.Entries).Score);
    }

    [PostgresFact]
    public async Task Current_user_rank_is_returned_outside_top_limit()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        await using var context = database.CreateContext();

        var a = await SeedUserAsync(context, "rank-a");
        var b = await SeedUserAsync(context, "rank-b");

        context.RushResults.AddRange(
            Result(a, 50),
            Result(b, 10));

        await context.SaveChangesAsync();

        await using var scope =
            factory.Services.CreateAsyncScope();

        var service = scope.ServiceProvider
            .GetRequiredService<RushLeaderboardService>();

        var response = await service.GetAsync(
            180, "alltime", null, b, 1);

        Assert.Single(response.Entries);
        Assert.NotNull(response.CurrentUser);
        Assert.Equal(2, response.CurrentUser.Rank);
        Assert.Equal(10, response.CurrentUser.Score);
    }


    private static RushSession CreateFinalizationSession(int? userId)
    {
        var now = DateTime.UtcNow;

        return new RushSession
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            ClientId = userId.HasValue
                ? null
                : Guid.NewGuid().ToString("N"),
            CountryCode = userId.HasValue ? "TR" : null,
            DurationSeconds = 180,
            CurrentPuzzleId = 1,
            CurrentMoveIndex = 1,
            UsedPuzzleIds = [1],
            StartedAtUtc = now,
            DeadlineUtc = now.AddSeconds(180)
        };
    }

    private static async Task CompleteFinalizationSessionAsync(
        IRushSessionStore store,
        RushSession session)
    {
        Assert.True(await store.CreateAsync(session));

        session.Score = 1;
        session.Status = RushSessionStatus.PuzzlePoolExhausted;
        session.CompletedAtUtc = DateTime.UtcNow;

        var operation = new RushOperationRecord(
            Guid.NewGuid(),
            "finalization-test",
            1,
            "{}");

        var result = await store.TryUpdateAsync(
            session, 0, operation);

        Assert.Equal(RushUpdateResult.Success, result.Result);
    }

    [PostgresRedisFact]
    public async Task Concurrent_abandon_preserves_only_history_and_releases_owner()
    {
        await using var database = await PostgresTestDatabase.CreateMigratedAsync();
        await using var redis = await RedisTestDatabase.CreateAsync();
        using var factory = new TestWebApplicationFactory(database, RedisTestDatabase.ConnectionString);
        await using var context = database.CreateContext();
        var userId = await SeedUserAsync(context, "abandon");
        await using var scope = factory.Services.CreateAsyncScope();
        var services = scope.ServiceProvider;
        var store = services.GetRequiredService<IRushSessionStore>();
        var session = CreateFinalizationSession(userId);
        Assert.True(await store.CreateAsync(session));
        session.Score = 1;
        var operation = new RushOperationRecord(Guid.NewGuid(), "scored", 1, "{}");
        Assert.Equal(RushUpdateResult.Success,
            (await store.TryUpdateAsync(session, 0, operation)).Result);

        async Task Abandon()
        {
            await using var request = factory.Services.CreateAsyncScope();
            var service = request.ServiceProvider.GetRequiredService<IRushService>();
            var response = await service.AbandonAsync(session.Id, userId, null);
            Assert.Equal(RushSessionStatus.Abandoned, response.Status);
        }

        await Task.WhenAll(Abandon(), Abandon());
        Assert.True((await store.GetAsync(session.Id))!.IsFinalized);
        Assert.Null(await store.GetActiveAsync(userId, null));
        var replacement = CreateFinalizationSession(userId);
        Assert.True(await store.CreateAsync(replacement));
        await Abandon();
        Assert.Equal(replacement.Id, (await store.GetActiveAsync(userId, null))!.Id);
        Assert.Equal(1, await context.RushResults.CountAsync());
        Assert.False(await context.RushLeaderboardOutboxes.AnyAsync());
        var statistics = services.GetRequiredService<RushStatisticsService>();
        var stats = await statistics.GetStatsAsync(userId, 180);
        Assert.Equal(0, stats.TotalGames);
        Assert.Equal(0, stats.TotalSolved);
        Assert.Equal(0, stats.BestScore);
        Assert.Equal(0, stats.AverageScore);
        var history = await statistics.GetHistoryAsync(userId, 180, 1, 10);
        Assert.Equal(RushSessionStatus.Abandoned, Assert.Single(history.Entries).CompletionReason);
        var leaderboard = services.GetRequiredService<RushLeaderboardService>();
        foreach (var country in new string?[] { null, "TR" })
            Assert.Empty((await leaderboard.GetAsync(180, "alltime", country, userId, 50)).Entries);

        // The HTTP fixture shares its Redis namespace across disposable schemas.
        await services.GetRequiredService<IRushService>()
            .AbandonAsync(replacement.Id, userId, null);
    }

    [PostgresRedisFact]
    public async Task Finalization_creates_result_and_outbox()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var redis =
            await RedisTestDatabase.CreateAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        await using var context = database.CreateContext();

        var userId = await SeedUserAsync(
            context, "finalization");

        await using var scope =
            factory.Services.CreateAsyncScope();

        var store = scope.ServiceProvider
            .GetRequiredService<IRushSessionStore>();

        var finalizer = scope.ServiceProvider
            .GetRequiredService<RushResultFinalizer>();

        var session = CreateFinalizationSession(userId);

        await CompleteFinalizationSessionAsync(store, session);

        await finalizer.FinalizeAsync(session);

        var result = await context.RushResults
            .SingleAsync(x => x.SessionId == session.Id);

        Assert.Equal(userId, result.UserId);
        Assert.Equal(1, result.Score);

        var outbox = await context.RushLeaderboardOutboxes
            .SingleAsync();

        Assert.Equal(180, outbox.DurationSeconds);
        Assert.Equal("TR", outbox.CountryCode);
        Assert.Equal(0, outbox.RetryCount);
        Assert.Null(outbox.ProcessedAtUtc);

        var restored = await store.GetAsync(session.Id);

        Assert.NotNull(restored);
        Assert.True(restored.IsFinalized);
    }

    [PostgresRedisFact]
    public async Task Repeated_finalization_does_not_duplicate_result()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var redis =
            await RedisTestDatabase.CreateAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        await using var context = database.CreateContext();

        var userId = await SeedUserAsync(
            context, "finalization-repeat");

        await using var scope =
            factory.Services.CreateAsyncScope();

        var store = scope.ServiceProvider
            .GetRequiredService<IRushSessionStore>();

        var finalizer = scope.ServiceProvider
            .GetRequiredService<RushResultFinalizer>();

        var session = CreateFinalizationSession(userId);

        await CompleteFinalizationSessionAsync(store, session);

        var stale = Assert.IsType<RushSession>(
            await store.GetAsync(session.Id));

        await finalizer.FinalizeAsync(session);
        await finalizer.FinalizeAsync(stale);

        Assert.Equal(1, await context.RushResults.CountAsync());

        Assert.Equal(1,
            await context.RushLeaderboardOutboxes.CountAsync());
    }

    [PostgresRedisFact]
    public async Task Guest_finalization_does_not_create_database_result()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var redis =
            await RedisTestDatabase.CreateAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        await using var context = database.CreateContext();

        await using var scope =
            factory.Services.CreateAsyncScope();

        var store = scope.ServiceProvider
            .GetRequiredService<IRushSessionStore>();

        var finalizer = scope.ServiceProvider
            .GetRequiredService<RushResultFinalizer>();

        var session = CreateFinalizationSession(null);

        await CompleteFinalizationSessionAsync(store, session);

        await finalizer.FinalizeAsync(session);

        Assert.Equal(0, await context.RushResults.CountAsync());

        Assert.Equal(0,
            await context.RushLeaderboardOutboxes.CountAsync());

        var restored = await store.GetAsync(session.Id);

        Assert.NotNull(restored);
        Assert.True(restored.IsFinalized);
    }

    [PostgresRedisFact]
    public async Task Deleted_user_finalization_does_not_restore_results()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var redis =
            await RedisTestDatabase.CreateAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        await using var context = database.CreateContext();

        var userId = await SeedUserAsync(
            context, "finalization-deleted");

        await using var scope =
            factory.Services.CreateAsyncScope();

        var store = scope.ServiceProvider
            .GetRequiredService<IRushSessionStore>();

        var finalizer = scope.ServiceProvider
            .GetRequiredService<RushResultFinalizer>();

        var session = CreateFinalizationSession(userId);

        await CompleteFinalizationSessionAsync(store, session);

        var user = await context.Users.SingleAsync(
            x => x.Id == userId);

        context.Users.Remove(user);
        await context.SaveChangesAsync();

        await finalizer.FinalizeAsync(session);

        Assert.Equal(0, await context.RushResults.CountAsync());

        Assert.Equal(0,
            await context.RushLeaderboardOutboxes.CountAsync());

        var restored = await store.GetAsync(session.Id);

        Assert.NotNull(restored);
        Assert.True(restored.IsFinalized);
    }

}