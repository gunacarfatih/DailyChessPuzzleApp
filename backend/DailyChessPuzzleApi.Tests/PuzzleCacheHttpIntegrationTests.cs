using System.Diagnostics;
using System.Net.Sockets;
using System.Text.RegularExpressions;
using System.Data.Common;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using DailyChessPuzzleApi.DTOs.Auth;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Settings;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.TestHost;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Options;
using StackExchange.Redis;
using StackExchange.Redis.Profiling;
using Xunit;
using Xunit.Abstractions;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class PuzzleCacheHttpIntegrationTests(ITestOutputHelper output)
{
    private const string Password = "CacheTest123!";
    private const string Fen =
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1";

    [PostgresFact]
    public async Task Daily_start_reuses_the_assignment_loaded_by_today()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var puzzleId = await SeedPuzzlesAsync(database);
        var counter = new PuzzleQueryCounter();
        using var factory = new TestWebApplicationFactory(database, counter);
        using var client = factory.CreateClient();
        var user = await LoginAsync(database, factory);
        client.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue("Bearer", user.AccessToken);

        using var response = await client.GetAsync("/api/puzzle/today");
        response.EnsureSuccessStatusCode();
        Assert.Equal(1, counter.AssignmentQueryCount);

        counter.Reset();
        var started = await PostAsync(client, user, "session/start");

        Assert.Equal(puzzleId, started.GetProperty("puzzleId").GetInt32());
        Assert.Equal(0, counter.AssignmentQueryCount);
    }

    [PostgresFact]
    public async Task Daily_wrong_move_and_hint_use_warm_cache()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzlesAsync(database);

        var counter = new PuzzleQueryCounter();

        using var factory =
            new TestWebApplicationFactory(database, counter);

        using var client = factory.CreateClient();

        var user = await LoginAsync(database, factory);

        var started = await PostAsync(
            client, user, "session/start");

        var sessionId = started
            .GetProperty("sessionId").GetInt32();

        Assert.Equal(Fen,
            started.GetProperty("fen").GetString());

        Assert.Equal(1,
            started.GetProperty("currentMoveIndex").GetInt32());

        var cache = factory.Services
            .GetRequiredService<IPuzzleCacheService>();

        Assert.NotNull(await cache.GetAsync(puzzleId));

        counter.Reset();

        var wrong = await PostAsync(
            client, user, "move",
            new
            {
                sessionId,
                uci = "a7a6",
                expectedMoveIndex = 1
            });

        Assert.Equal(1,
            wrong.GetProperty("wrongMoves").GetInt32());

        Assert.Equal(1,
            wrong.GetProperty("currentMoveIndex").GetInt32());

        var hint = await PostAsync(
            client, user, $"hint?sessionId={sessionId}&expectedMoveIndex=1");

        Assert.True(
            hint.GetProperty("usedHint").GetBoolean());

        Assert.Equal("e7",
            hint.GetProperty("hintSquare").GetString());

        Assert.Equal(0, counter.QueryCount);

        await using var context = database.CreateContext();

        var session = await context.PuzzleGameSessions
            .SingleAsync(x => x.Id == sessionId);

        Assert.Equal(0, session.WrongMoves);
        Assert.False(session.UsedHint);
        var store = factory.Services.GetRequiredService<IGameSessionStore>();
        var live = Assert.IsType<GameSession>(await store.GetAsync(GameSessionType.Daily, sessionId));
        Assert.Equal(1, live.WrongMoves);
        Assert.True(live.UsedHint);
    }

    [PostgresFact]
    public async Task Daily_cache_invalidation_reloads_puzzle_once()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzlesAsync(database);

        var counter = new PuzzleQueryCounter();

        using var factory =
            new TestWebApplicationFactory(database, counter);

        using var client = factory.CreateClient();

        var user = await LoginAsync(database, factory);

        var started = await PostAsync(
            client, user, "session/start");

        var sessionId = started
            .GetProperty("sessionId").GetInt32();

        var cache = factory.Services
            .GetRequiredService<IPuzzleCacheService>();

        cache.Invalidate(puzzleId);

        counter.Reset();

        await PostAsync(
            client, user, "move",
            new
            {
                sessionId,
                uci = "a7a6",
                expectedMoveIndex = 1
            });

        Assert.Equal(1, counter.QueryCount);

        await PostAsync(
            client, user, $"hint?sessionId={sessionId}&expectedMoveIndex=1");

        Assert.Equal(1, counter.QueryCount);
    }

    [PostgresFact]
    public async Task Daily_completion_persists_attempt_and_profile_progress()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzlesAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var user = await LoginAsync(database, factory);

        var started = await PostAsync(
            client, user, "session/start");

        var sessionId = started
            .GetProperty("sessionId").GetInt32();

        var completed = await PostAsync(
            client, user, "move",
            new
            {
                sessionId,
                uci = "e7e5",
                expectedMoveIndex = 1
            });

        Assert.True(
            completed.GetProperty("isCompleted").GetBoolean());

        await using var context = database.CreateContext();

        var attempt = await context.PuzzleAttempts
            .SingleAsync(x =>
                x.UserId == user.UserId &&
                x.PuzzleId == puzzleId);

        Assert.True(attempt.Score > 0);
        Assert.Equal(0, attempt.WrongMoves);
        Assert.False(attempt.UsedHint);

        Assert.True(await context.ProfileProgress
            .AnyAsync(x =>
                x.UserId == user.UserId &&
                x.PuzzleAttemptId == attempt.Id));

        Assert.True(await context.BonusPuzzleAssignments
            .AnyAsync(x => x.UserId == user.UserId));
    }

    [PostgresFact]
    public async Task Bonus_wrong_move_and_hint_use_warm_cache()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedPuzzlesAsync(database);

        var counter = new PuzzleQueryCounter();

        using var factory =
            new TestWebApplicationFactory(database, counter);

        using var client = factory.CreateClient();

        var user = await LoginAsync(database, factory);

        await CompleteDailyAsync(client, user);

        var bonus = await PostAsync(
            client, user, "bonus/start");

        var puzzleId = bonus
            .GetProperty("puzzleId").GetInt32();

        var cache = factory.Services
            .GetRequiredService<IPuzzleCacheService>();

        Assert.NotNull(await cache.GetAsync(puzzleId));

        var initialFen = bonus.GetProperty("fen").GetString();

        Assert.False(string.IsNullOrWhiteSpace(initialFen));

        var initialMoves = bonus.GetProperty("playedMoves").GetRawText();

        counter.Reset();

        var wrong = await PostAsync(
            client, user, "bonus/move",
            new
            {
                uci = "a7a6",
                expectedMoveIndex = 1
            });

        Assert.Equal(1,
            wrong.GetProperty("wrongMoves").GetInt32());

        Assert.Equal(1,
            wrong.GetProperty("currentMoveIndex").GetInt32());

        Assert.Equal(initialFen,
            wrong.GetProperty("fen").GetString());

        Assert.Equal(initialMoves,
            wrong.GetProperty("playedMoves").GetRawText());

        Assert.Equal(puzzleId,
            wrong.GetProperty("puzzleId").GetInt32());

        Assert.Equal(System.Text.Json.JsonValueKind.Null,
            wrong.GetProperty("sessionId").ValueKind);

        var hint = await PostAsync(
            client, user, "bonus/hint?expectedMoveIndex=1");

        Assert.True(
            hint.GetProperty("usedHint").GetBoolean());

        Assert.Equal("e7",
            hint.GetProperty("hintSquare").GetString());

        Assert.Equal(initialFen,
            hint.GetProperty("fen").GetString());

        Assert.Equal(initialMoves,
            hint.GetProperty("playedMoves").GetRawText());

        Assert.Equal(puzzleId,
            hint.GetProperty("puzzleId").GetInt32());

        Assert.Equal(System.Text.Json.JsonValueKind.Null,
            hint.GetProperty("sessionId").ValueKind);

        Assert.Equal(1,
            hint.GetProperty("currentMoveIndex").GetInt32());

        Assert.Equal(1,
            hint.GetProperty("wrongMoves").GetInt32());

        Assert.Equal(1,
            hint.GetProperty("hintCount").GetInt32());

        Assert.Equal("e7",
            hint.GetProperty("hintFromSquare").GetString());

        Assert.Equal("e5",
            hint.GetProperty("hintToSquare").GetString());

        Assert.False(
            hint.GetProperty("canUseHint").GetBoolean());

        Assert.Equal(0, counter.QueryCount);

        await using var context = database.CreateContext();

        var assignment = await context.BonusPuzzleAssignments
            .SingleAsync(x => x.UserId == user.UserId);

        Assert.Equal(0, assignment.WrongMoves);
        Assert.False(assignment.UsedHint);
        var store = factory.Services.GetRequiredService<IGameSessionStore>();
        var live = Assert.IsType<GameSession>(await store.GetAsync(GameSessionType.Bonus, assignment.Id));
        Assert.Equal(1, live.WrongMoves);
        Assert.True(live.UsedHint);
    }

    [PostgresFact]
    public async Task Bonus_cache_invalidation_reloads_puzzle_once()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedPuzzlesAsync(database);

        var counter = new PuzzleQueryCounter();

        using var factory =
            new TestWebApplicationFactory(database, counter);

        using var client = factory.CreateClient();

        var user = await LoginAsync(database, factory);

        await CompleteDailyAsync(client, user);

        var bonus = await PostAsync(
            client, user, "bonus/start");

        var puzzleId = bonus
            .GetProperty("puzzleId").GetInt32();

        var cache = factory.Services
            .GetRequiredService<IPuzzleCacheService>();

        cache.Invalidate(puzzleId);

        counter.Reset();

        await PostAsync(
            client, user, "bonus/move",
            new
            {
                uci = "a7a6",
                expectedMoveIndex = 1
            });

        Assert.Equal(1, counter.QueryCount);

        await PostAsync(
            client, user, "bonus/hint?expectedMoveIndex=1");

        Assert.Equal(1, counter.QueryCount);
    }

    [PostgresFact]
    public async Task Bonus_completion_persists_attempt_and_profile_progress()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedPuzzlesAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var user = await LoginAsync(database, factory);

        await CompleteDailyAsync(client, user);

        var bonus = await PostAsync(
            client, user, "bonus/start");

        var puzzleId = bonus
            .GetProperty("puzzleId").GetInt32();

        await PostAsync(
            client, user, "bonus/move",
            new
            {
                uci = "e7e5",
                expectedMoveIndex = 1
            });

        var completed = await PostAsync(
            client, user, "bonus/submit");

        Assert.True(
            completed.GetProperty("isCompleted").GetBoolean());

        await using var context = database.CreateContext();

        var attempt = await context.PuzzleAttempts
            .SingleAsync(x =>
                x.UserId == user.UserId &&
                x.PuzzleId == puzzleId);

        Assert.True(attempt.Score > 0);

        Assert.True(await context.ProfileProgress
            .AnyAsync(x =>
                x.UserId == user.UserId &&
                x.PuzzleAttemptId == attempt.Id &&
                x.Kind == "bonus"));

        var assignment = await context.BonusPuzzleAssignments
            .SingleAsync(x => x.UserId == user.UserId);

        Assert.True(assignment.IsCompleted);
        Assert.Equal(attempt.Id, assignment.PuzzleAttemptId);
    }

    [PostgresFact]
    public async Task Cached_puzzle_does_not_bypass_session_ownership()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var puzzleId = await SeedPuzzlesAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var owner = await LoginAsync(database, factory);
        var other = await LoginAsync(database, factory);

        var started = await PostAsync(
            client, owner, "session/start");

        var sessionId = started
            .GetProperty("sessionId").GetInt32();

        var cache = factory.Services
            .GetRequiredService<IPuzzleCacheService>();

        Assert.NotNull(await cache.GetAsync(puzzleId));

        using var request = new HttpRequestMessage(
            HttpMethod.Post, "/api/puzzle/move");

        request.Headers.Authorization =
            new AuthenticationHeaderValue(
                "Bearer", other.AccessToken);

        request.Content = JsonContent.Create(new
        {
            sessionId,
            uci = "e7e5",
            expectedMoveIndex = 1
        });

        using var response = await client.SendAsync(request);

        Assert.False(response.IsSuccessStatusCode);

        await using var context = database.CreateContext();

        var session = await context.PuzzleGameSessions
            .SingleAsync(x => x.Id == sessionId);

        Assert.Equal(owner.UserId, session.UserId);
        Assert.Equal(1, session.CurrentMoveIndex);
        Assert.Equal(0, session.WrongMoves);
        Assert.False(session.IsCompleted);

        Assert.False(await context.PuzzleAttempts
            .AnyAsync());
    }

    [PostgresFact]
    public async Task Daily_start_does_not_expose_future_solution_moves()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedPuzzlesAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var user = await LoginAsync(database, factory);

        var started = await PostAsync(
            client, user, "session/start");

        Assert.False(started.TryGetProperty(
            "moves", out _));

        Assert.False(started.TryGetProperty(
            "solution", out _));

        var playedMoves = started
            .GetProperty("playedMoves")
            .EnumerateArray()
            .Select(x => x.GetString())
            .ToArray();

        Assert.Equal(
            new[] { "e2e4" }, playedMoves);

        Assert.DoesNotContain("e7e5", playedMoves);
    }

    [PostgresFact]
    public async Task Bonus_start_does_not_expose_future_solution_moves()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedPuzzlesAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var user = await LoginAsync(database, factory);

        await CompleteDailyAsync(client, user);

        var started = await PostAsync(
            client, user, "bonus/start");

        Assert.False(started.TryGetProperty(
            "moves", out _));

        Assert.False(started.TryGetProperty(
            "solution", out _));

        var playedMoves = started
            .GetProperty("playedMoves")
            .EnumerateArray()
            .Select(x => x.GetString())
            .ToArray();

        Assert.Equal(
            new[] { "e2e4" }, playedMoves);

        Assert.DoesNotContain("e7e5", playedMoves);
    }

    private static async Task CompleteDailyAsync(
        HttpClient client,
        AuthResponse user)
    {
        var started = await PostAsync(
            client, user, "session/start");

        var sessionId = started
            .GetProperty("sessionId").GetInt32();

        var completed = await PostAsync(
            client, user, "move",
            new
            {
                sessionId,
                uci = "e7e5",
                expectedMoveIndex = 1
            });

        Assert.True(
            completed.GetProperty("isCompleted").GetBoolean());
    }

    [PostgresFact]
    public async Task Daily_operation_replays_exact_response_and_rejects_conflict_and_foreign_owner()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        await SeedPuzzlesAsync(database);
        using var factory = new TestWebApplicationFactory(database);
        using var client = factory.CreateClient();
        var owner = await LoginAsync(database, factory);
        var foreignUser = await LoginAsync(database, factory);
        var start = await PostAsync(client, owner, "session/start");
        var sessionId = start.GetProperty("sessionId").GetInt32();
        var operationId = Guid.NewGuid();
        var payload = new { sessionId, uci = "a7a6", expectedMoveIndex = 1, operationId };

        var first = await PostAsync(client, owner, "move", payload);
        var replay = await PostAsync(client, owner, "move", payload);
        Assert.Equal(first.GetRawText(), replay.GetRawText());
        Assert.Equal(1, replay.GetProperty("wrongMoves").GetInt32());

        var hintId = Guid.NewGuid();
        var hint = await PostAsync(client, owner, $"hint?sessionId={sessionId}&operationId={hintId}&expectedMoveIndex=1");
        var replayedHint = await PostAsync(client, owner, $"hint?sessionId={sessionId}&operationId={hintId}&expectedMoveIndex=1");
        Assert.Equal(hint.GetRawText(), replayedHint.GetRawText());

        using var conflict = await SendMoveAsync(
            client, owner, new { sessionId, uci = "a7a5", expectedMoveIndex = 1, operationId });
        Assert.Equal(HttpStatusCode.Conflict, conflict.StatusCode);
        using var rejected = await SendMoveAsync(client, foreignUser, payload);
        Assert.Equal(HttpStatusCode.NotFound, rejected.StatusCode);
    }

    [PostgresFact]
    public async Task Recovery_worker_persists_pending_daily_result_after_database_failure()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var puzzleId = await SeedPuzzlesAsync(database);
        var failure = new FailNextAttemptInsert();
        using var factory = new TestWebApplicationFactory(database, failure);
        using var client = factory.CreateClient();
        var owner = await LoginAsync(database, factory);
        var start = await PostAsync(client, owner, "session/start");
        var sessionId = start.GetProperty("sessionId").GetInt32();
        var payload = new { sessionId, uci = "e7e5", expectedMoveIndex = 1, operationId = Guid.NewGuid() };

        using var failed = await SendMoveAsync(client, owner, payload);
        Assert.Equal(HttpStatusCode.InternalServerError, failed.StatusCode);
        var store = factory.Services.GetRequiredService<IGameSessionStore>();
        var pending = Assert.IsType<GameSession>(await store.GetAsync(GameSessionType.Daily, sessionId));
        Assert.Equal(GameSessionStatus.PendingFinalization, pending.Status);
        await using (var context = database.CreateContext())
            Assert.False(await context.PuzzleAttempts.AnyAsync());

        using var worker = new GameSessionRecoveryService(store,
            factory.Services.GetRequiredService<IServiceScopeFactory>(),
            NullLogger<GameSessionRecoveryService>.Instance);
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(30));
        try
        {
            await worker.StartAsync(timeout.Token);
            while ((await store.GetAsync(GameSessionType.Daily, sessionId))?.IsFinalized != true)
                await Task.Delay(100, timeout.Token);
        }
        finally
        {
            await worker.StopAsync(CancellationToken.None);
        }

        var replay = await PostAsync(client, owner, "move", payload);
        Assert.True(replay.GetProperty("isSolved").GetBoolean());
        Assert.True(replay.GetProperty("score").GetDecimal() > 0);
        await using var finalContext = database.CreateContext();
        Assert.Equal(1, await finalContext.PuzzleAttempts.CountAsync(x => x.PuzzleId == puzzleId));
    }

    [PostgresRedisFact]
    public async Task First_attempt_denies_reset_and_replay_does_not_change_rewards()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        await SeedPuzzlesAsync(database);
        using var factory = new TestWebApplicationFactory(database);
        using var client = factory.CreateClient();
        var owner = await LoginAsync(database, factory);
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", owner.AccessToken);
        var first = await PostAsync(client, owner, "session/start");
        var id = first.GetProperty("sessionId").GetInt32();
        await PostAsync(client, owner, $"hint?sessionId={id}&expectedMoveIndex=1");
        using var denied = await client.PostAsync($"/api/puzzle/session/{id}/reset?isReplay=true", null);
        Assert.Equal(HttpStatusCode.Forbidden, denied.StatusCode);
        var resumed = await PostAsync(client, owner, "session/start?requireCleanPractice=true&clientId=another-device");
        Assert.Equal(id, resumed.GetProperty("sessionId").GetInt32());
        Assert.Equal(first.GetProperty("startedAtUtc").GetDateTime(), resumed.GetProperty("startedAtUtc").GetDateTime());
        Assert.True(resumed.GetProperty("usedHint").GetBoolean());
        var solved = await PostAsync(client, owner, "move", new { sessionId = id, uci = "e7e5" });

        await using var db = database.CreateContext();
        var xp = await db.ProfileProgress.SumAsync(x => x.Xp);
        var achievements = await db.UserAchievements.CountAsync();
        var outbox = await db.LeaderboardCacheOutboxes.CountAsync();
        var replay = await PostAsync(client, owner, "session/start");
        var practiceId = replay.GetProperty("sessionId").GetInt32();
        using var reset = await client.PostAsync($"/api/puzzle/session/{practiceId}/reset", null);
        Assert.Equal(HttpStatusCode.NoContent, reset.StatusCode);
        var fresh = await PostAsync(client, owner, "session/start?requireCleanPractice=true");
        Assert.NotEqual(practiceId, fresh.GetProperty("sessionId").GetInt32());
        var result = await PostAsync(client, owner, "move", new { sessionId = fresh.GetProperty("sessionId").GetInt32(), uci = "e7e5" });
        Assert.True(result.GetProperty("score").GetDecimal() > 0);
        Assert.Equal(solved.GetProperty("score").GetDecimal(), (await db.PuzzleAttempts.SingleAsync()).Score);
        Assert.Equal(xp, await db.ProfileProgress.SumAsync(x => x.Xp));
        Assert.Equal(achievements, await db.UserAchievements.CountAsync());
        Assert.Equal(outbox, await db.LeaderboardCacheOutboxes.CountAsync());
        Assert.False(await db.BonusPuzzleAssignments.AnyAsync());
    }

    [PostgresFact]
    public async Task Redis_key_loss_denies_a_new_scored_session()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        await SeedPuzzlesAsync(database);
        using var factory = new TestWebApplicationFactory(database);
        using var client = factory.CreateClient();
        var owner = await LoginAsync(database, factory);
        var start = await PostAsync(client, owner, "session/start");
        var sessionId = start.GetProperty("sessionId").GetInt32();
        await using var context = database.CreateContext();
        Assert.True(await TestGameSessionStore.DeleteSessionAsync(context, GameSessionType.Daily, sessionId));

        using var lost = await SendMoveAsync(client, owner, new { sessionId, uci = "e7e5", expectedMoveIndex = 1 });
        Assert.Equal(HttpStatusCode.NotFound, lost.StatusCode);
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", owner.AccessToken);
        using var restart = await client.PostAsync("/api/puzzle/session/start", null);
        Assert.Equal(HttpStatusCode.ServiceUnavailable, restart.StatusCode);
        Assert.Equal(sessionId, await context.PuzzleGameSessions.Select(s => s.Id).SingleAsync());
        Assert.False(await context.PuzzleAttempts.AnyAsync());
    }

    [PostgresFact]
    public async Task Bonus_redis_key_loss_cannot_restart_or_award_points()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        await SeedPuzzlesAsync(database);
        using var factory = new TestWebApplicationFactory(database);
        using var client = factory.CreateClient();
        var owner = await LoginAsync(database, factory);
        var daily = await PostAsync(client, owner, "session/start");
        await PostAsync(client, owner, "move", new
        {
            sessionId = daily.GetProperty("sessionId").GetInt32(),
            uci = "e7e5",
            expectedMoveIndex = 1
        });
        await PostAsync(client, owner, "bonus/start");
        await using var context = database.CreateContext();
        var assignment = await context.BonusPuzzleAssignments.AsNoTracking().SingleAsync();
        Assert.True(await TestGameSessionStore.DeleteSessionAsync(context, GameSessionType.Bonus, assignment.Id));
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", owner.AccessToken);

        using var restart = await client.PostAsync("/api/puzzle/bonus/start", null);
        Assert.Equal(HttpStatusCode.Conflict, restart.StatusCode);
        using var submit = await client.PostAsync("/api/puzzle/bonus/submit", null);
        Assert.Equal(HttpStatusCode.Conflict, submit.StatusCode);
        Assert.False(await context.PuzzleAttempts.AnyAsync(x => x.PuzzleId == assignment.PuzzleId));
    }

    [PostgresFact]
    public async Task Redis_failure_after_database_commit_replays_without_duplicate_awards()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var puzzleId = await SeedPuzzlesAsync(database);
        await using var context = database.CreateContext();
        var underlyingStore = TestGameSessionStore.Create(context);
        var store = new FailFinalizationAcknowledgement(underlyingStore);
        using var factory = new TestWebApplicationFactory(database);
        using var configured = factory.WithWebHostBuilder(builder => builder.ConfigureTestServices(services =>
        {
            services.RemoveAll<IGameSessionStore>();
            services.AddSingleton<IGameSessionStore>(store);
        }));
        using var client = configured.CreateClient();
        var owner = await LoginAsync(database, factory);
        var start = await PostAsync(client, owner, "session/start");
        var sessionId = start.GetProperty("sessionId").GetInt32();
        var payload = new { sessionId, uci = "e7e5", expectedMoveIndex = 1, operationId = Guid.NewGuid() };

        using var interrupted = await SendMoveAsync(client, owner, payload);
        Assert.Equal(HttpStatusCode.ServiceUnavailable, interrupted.StatusCode);
        var pending = Assert.IsType<GameSession>(await store.GetAsync(GameSessionType.Daily, sessionId));
        Assert.Equal(GameSessionStatus.PendingFinalization, pending.Status);
        var attempt = await context.PuzzleAttempts.AsNoTracking().SingleAsync(x => x.PuzzleId == puzzleId);
        var progressCount = await context.ProfileProgress.CountAsync();
        var outboxCount = await context.LeaderboardCacheOutboxes.CountAsync();
        Assert.True(progressCount > 0);
        Assert.True(outboxCount > 0);

        var replay = await PostAsync(client, owner, "move", payload);
        Assert.Equal(attempt.Score, replay.GetProperty("score").GetDecimal());
        Assert.Equal(1, await context.PuzzleAttempts.CountAsync(x => x.PuzzleId == puzzleId));
        Assert.Equal(progressCount, await context.ProfileProgress.CountAsync());
        Assert.Equal(outboxCount, await context.LeaderboardCacheOutboxes.CountAsync());
        Assert.True((await store.GetAsync(GameSessionType.Daily, sessionId))?.IsFinalized);
    }

    private sealed class FailFinalizationAcknowledgement(IGameSessionStore inner) : IGameSessionStore
    {
        private int _fail = 1;

        public Task<GameSession?> GetAsync(GameSessionType type, int sessionId) =>
            inner.GetAsync(type, sessionId);

        public IAsyncEnumerable<GameSession> GetUnfinalizedAsync(CancellationToken cancellationToken = default) =>
            inner.GetUnfinalizedAsync(cancellationToken);

        public Task<int?> GetBonusSessionIdAsync(int userId, DateOnly puzzleDate) =>
            inner.GetBonusSessionIdAsync(userId, puzzleDate);

        public Task RememberBonusSessionAsync(GameSession session) => inner.RememberBonusSessionAsync(session);

        public Task<bool> CreateAsync(GameSession session) => inner.CreateAsync(session);

        public Task<GameSessionUpdateResult> TryUpdateAsync(GameSession session, long expectedVersion)
        {
            if (session.Status == GameSessionStatus.Finalized && Interlocked.Exchange(ref _fail, 0) == 1)
                throw new RedisConnectionException(ConnectionFailureType.SocketFailure, CommandFlags.None, "Test Redis outage after SQL commit.");

            return inner.TryUpdateAsync(session, expectedVersion);
        }

        public Task<GameSessionOperationRecord?> GetOperationAsync(
            GameSessionType type, int sessionId, Guid operationId, int? userId, string? clientId) =>
            inner.GetOperationAsync(type, sessionId, operationId, userId, clientId);

        public Task<GameSessionOperationResult> TryApplyOperationAsync(
            GameSession session, long expectedVersion, GameSessionOperation operation, string responseJson) =>
            inner.TryApplyOperationAsync(session, expectedVersion, operation, responseJson);
    }

    [PostgresRedisFact]
    public async Task Warm_daily_and_bonus_operation_replays_measure_redis_and_do_not_write_postgres()
    {
        await using var database = await PostgresTestDatabase.CreateMigratedAsync();
        await using var redis = await RedisTestDatabase.CreateAsync();
        await SeedPuzzlesAsync(database);
        var counter = new PuzzleQueryCounter();
        var store = new RedisGameSessionStore(redis.Connection,
            Options.Create(new GameSessionSettings { KeyPrefix = redis.CreateKey("game") }));
        using var factory = new TestWebApplicationFactory(database, counter);
        using var host = factory.WithWebHostBuilder(builder => builder.ConfigureTestServices(services =>
        {
            services.RemoveAll<IGameSessionStore>();
            services.AddSingleton<IGameSessionStore>(store);
        }));
        using var client = host.CreateClient();
        var owner = await LoginAsync(database, factory);
        await CompleteDailyAsync(client, owner);
        var daily = await PostAsync(client, owner, "session/start");
        var sessionId = daily.GetProperty("sessionId").GetInt32();
        await PostAsync(client, owner, "bonus/start");

        ProfilingSession? profiling = null;
        redis.Connection.RegisterProfiler(() => Volatile.Read(ref profiling)!);
        foreach (var bonus in new[] { false, true })
        {
            var label = bonus ? "bonus" : "daily";
            var movePath = bonus ? "bonus/move" : "move";
            var hintPath = bonus ? "bonus/hint?expectedMoveIndex=1" : $"hint?sessionId={sessionId}&expectedMoveIndex=1";
            var delimiter = "&";
            var hintOperationId = Guid.NewGuid();
            var moveOperationId = Guid.NewGuid();

            await PostAsync(client, owner,
                $"{hintPath}{delimiter}operationId={hintOperationId:D}");

            await PostAsync(client, owner, movePath,
                new
                {
                    sessionId,
                    uci = "a7a6",
                    expectedMoveIndex = 1,
                    operationId = moveOperationId
                });

            counter.Reset();
            var timings = new List<double>();
            var session = new ProfilingSession();
            Volatile.Write(ref profiling, session);
            try
            {
                for (var i = 0; i < 12; i++)
                {
                    var start = Stopwatch.GetTimestamp();
                    if (i % 2 == 0)
                    {
                        await PostAsync(client, owner, movePath,
                            new { sessionId, uci = "a7a6", expectedMoveIndex = 1, operationId = moveOperationId });
                    }
                    else
                    {
                        await PostAsync(client, owner, $"{hintPath}{delimiter}operationId={hintOperationId:D}");
                    }
                    timings.Add(Stopwatch.GetElapsedTime(start).TotalMilliseconds);
                }
            }
            finally
            {
                Volatile.Write(ref profiling, null);
            }

            var redisTimes = session.FinishProfiling().Select(command => command.ElapsedTime.TotalMilliseconds).ToArray();
            Assert.NotEmpty(redisTimes);
            Assert.Equal(0, counter.WriteCommandCount);
            Assert.Equal(0, counter.ExclusiveLockCount);
            Assert.Equal(0, counter.QueryCount);
            Assert.Equal(0, counter.BonusAssignmentQueryCount);
            output.WriteLine(
                $"{label}: {timings.Count} HTTP operation replays, SQL commands={counter.CommandCount}, " +
                $"SQL writes={counter.WriteCommandCount}, exclusive SQL locks={counter.ExclusiveLockCount}, " +
                $"HTTP p50={Percentile(timings, 0.50):F3} ms, p95={Percentile(timings, 0.95):F3} ms, " +
                $"Redis commands={redisTimes.Length}, Redis p50={Percentile(redisTimes, 0.50):F3} ms, " +
                $"p95={Percentile(redisTimes, 0.95):F3} ms");
        }
    }

    [PostgresRedisFact]
    public async Task Real_redis_connection_failure_returns_503_without_writing_game_progress()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        await SeedPuzzlesAsync(database);
        using var factory = new TestWebApplicationFactory(database);
        using var client = factory.CreateClient();
        var owner = await LoginAsync(database, factory);
        var start = await PostAsync(client, owner, "session/start");
        var sessionId = start.GetProperty("sessionId").GetInt32();

        // Reserve a local port without listening, so Redis gets a real connection failure.
        using var socket = new Socket(AddressFamily.InterNetwork, SocketType.Stream, ProtocolType.Tcp);
        socket.Bind(new IPEndPoint(IPAddress.Loopback, 0));
        var endpoint = (IPEndPoint)socket.LocalEndPoint!;
        var options = new ConfigurationOptions
        {
            AbortOnConnectFail = false,
            BacklogPolicy = BacklogPolicy.FailFast,
            ConnectRetry = 0,
            ConnectTimeout = 500
        };
        options.EndPoints.Add(endpoint);
        using var unavailable = await ConnectionMultiplexer.ConnectAsync(options);
        var store = new RedisGameSessionStore(unavailable, Options.Create(new GameSessionSettings()));
        using var interruptedHost = factory.WithWebHostBuilder(builder => builder.ConfigureTestServices(services =>
        {
            services.RemoveAll<IGameSessionStore>();
            services.AddSingleton<IGameSessionStore>(store);
        }));
        using var interruptedClient = interruptedHost.CreateClient();
        var operation = new { sessionId, uci = "a7a6", expectedMoveIndex = 1, operationId = Guid.NewGuid() };

        using var failure = await SendMoveAsync(interruptedClient, owner, operation);
        Assert.Equal(HttpStatusCode.ServiceUnavailable, failure.StatusCode);
        await using var context = database.CreateContext();
        Assert.False(await context.PuzzleAttempts.AnyAsync());
        var reservation = await context.PuzzleGameSessions.AsNoTracking().SingleAsync(s => s.Id == sessionId);
        Assert.Equal(0, reservation.WrongMoves);

        var recovered = await PostAsync(client, owner, "move", operation);
        Assert.Equal(1, recovered.GetProperty("wrongMoves").GetInt32());
        var replayed = await PostAsync(client, owner, "move", operation);
        Assert.Equal(recovered.GetRawText(), replayed.GetRawText());
    }

    private static double Percentile(IEnumerable<double> samples, double rank)
    {
        var sorted = samples.Order().ToArray();
        return sorted[(int)Math.Ceiling(sorted.Length * rank) - 1];
    }

    private static async Task<HttpResponseMessage> SendMoveAsync(HttpClient client, AuthResponse user, object payload)
    {
        using var request = new HttpRequestMessage(HttpMethod.Post, "/api/puzzle/move")
        {
            Content = JsonContent.Create(payload)
        };
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", user.AccessToken);
        return await client.SendAsync(request);
    }

    private sealed class FailNextAttemptInsert : DbCommandInterceptor
    {
        private int _fail = 1;

        public override ValueTask<InterceptionResult<DbDataReader>> ReaderExecutingAsync(
            DbCommand command, CommandEventData eventData, InterceptionResult<DbDataReader> result,
            CancellationToken cancellationToken = default)
        {
            if (command.CommandText.Contains("INSERT INTO \"PuzzleAttempts\"", StringComparison.Ordinal) &&
                Interlocked.Exchange(ref _fail, 0) == 1)
                throw new InvalidOperationException("Test failure before attempt insert.");

            return base.ReaderExecutingAsync(command, eventData, result, cancellationToken);
        }
    }

    private static async Task<JsonElement> PostAsync(
        HttpClient client,
        AuthResponse user,
        string path,
        object? body = null)
    {
        using var request = new HttpRequestMessage(
            HttpMethod.Post,
            $"/api/puzzle/{path}");

        request.Headers.Authorization =
            new AuthenticationHeaderValue(
                "Bearer", user.AccessToken);

        if (body != null)
        {
            request.Content = JsonContent.Create(body);
        }

        using var response = await client.SendAsync(request);

        var content =
            await response.Content.ReadAsStringAsync();

        Assert.True(
            response.StatusCode == HttpStatusCode.OK,
            $"POST {path}: {response.StatusCode}\n{content}");

        using var json = JsonDocument.Parse(content);

        Assert.True(json.RootElement
            .GetProperty("success").GetBoolean());

        return json.RootElement
            .GetProperty("data").Clone();
    }

    private static async Task<AuthResponse> LoginAsync(
        PostgresTestDatabase database,
        TestWebApplicationFactory factory)
    {
        var suffix = Guid.NewGuid().ToString("N")[..12];

        var user = new User
        {
            Username = $"cache_{suffix}",
            FirstName = "Cache",
            LastName = "Test",
            Email = $"cache_{suffix}@example.test",
            EmailVerified = true,
            CountryCode = "TR",
            CreatedAtUtc = DateTime.UtcNow
        };

        user.PasswordHash =
            new PasswordHasher<User>()
                .HashPassword(user, Password);

        await using (var context = database.CreateContext())
        {
            context.Users.Add(user);

            await context.SaveChangesAsync();
        }

        await using var scope =
            factory.Services.CreateAsyncScope();

        var auth = scope.ServiceProvider
            .GetRequiredService<IAuthService>();

        return await auth.LoginAsync(
            new LoginRequest
            {
                Email = user.Email,
                Password = Password
            },
            CancellationToken.None);
    }

    private static async Task<int> SeedPuzzlesAsync(
        PostgresTestDatabase database)
    {
        await using var context = database.CreateContext();

        var daily = CreatePuzzle(1800);
        var bonus = CreatePuzzle(2800);

        context.Puzzles.AddRange(daily, bonus);

        await context.SaveChangesAsync();

        context.DailyPuzzles.Add(new DailyPuzzle
        {
            PuzzleId = daily.Id,
            PuzzleDate = DateOnly.FromDateTime(DateTime.UtcNow),
            Audience = PuzzleAudience.Registered
        });

        await context.SaveChangesAsync();

        return daily.Id;
    }

    private static Puzzle CreatePuzzle(int rating)
    {
        return new Puzzle
        {
            LichessPuzzleId = Guid.NewGuid().ToString("N"),
            Fen = Fen,
            Moves = "e2e4 e7e5",
            Rating = rating,
            Popularity = 100,
            Themes = "opening",
            IsActive = true
        };
    }

    private sealed class PuzzleQueryCounter
        : DbCommandInterceptor
    {
        private int _queryCount;
        private int _assignmentQueryCount;
        private int _commandCount;
        private int _writeCommandCount;
        private int _exclusiveLockCount;
        private int _bonusAssignmentQueryCount;
        private static readonly Regex WriteCommand = new(
            @"(?:^|;)\s*(INSERT|UPDATE|DELETE|MERGE|TRUNCATE)\b",
            RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);

        public int CommandCount => Volatile.Read(ref _commandCount);
        public int WriteCommandCount => Volatile.Read(ref _writeCommandCount);
        public int ExclusiveLockCount => Volatile.Read(ref _exclusiveLockCount);
        public int BonusAssignmentQueryCount => Volatile.Read(ref _bonusAssignmentQueryCount);

        public int AssignmentQueryCount => Volatile.Read(ref _assignmentQueryCount);

        public int QueryCount =>
            Volatile.Read(ref _queryCount);

        public void Reset()
        {
            Interlocked.Exchange(ref _queryCount, 0);
            Interlocked.Exchange(ref _assignmentQueryCount, 0);
            Interlocked.Exchange(ref _commandCount, 0);
            Interlocked.Exchange(ref _writeCommandCount, 0);
            Interlocked.Exchange(ref _exclusiveLockCount, 0);
            Interlocked.Exchange(ref _bonusAssignmentQueryCount, 0);
        }

        public override InterceptionResult<DbDataReader>
            ReaderExecuting(
                DbCommand command,
                CommandEventData eventData,
                InterceptionResult<DbDataReader> result)
        {
            Count(command);

            return base.ReaderExecuting(
                command, eventData, result);
        }

        public override ValueTask<
            InterceptionResult<DbDataReader>>
            ReaderExecutingAsync(
                DbCommand command,
                CommandEventData eventData,
                InterceptionResult<DbDataReader> result,
                CancellationToken cancellationToken = default)
        {
            Count(command);

            return base.ReaderExecutingAsync(
                command,
                eventData,
                result,
                cancellationToken);
        }

        public override ValueTask<InterceptionResult<int>> NonQueryExecutingAsync(
            DbCommand command, CommandEventData eventData, InterceptionResult<int> result,
            CancellationToken cancellationToken = default)
        {
            Count(command);
            return base.NonQueryExecutingAsync(command, eventData, result, cancellationToken);
        }

        public override ValueTask<InterceptionResult<object>> ScalarExecutingAsync(
            DbCommand command, CommandEventData eventData, InterceptionResult<object> result,
            CancellationToken cancellationToken = default)
        {
            Count(command);
            return base.ScalarExecutingAsync(command, eventData, result, cancellationToken);
        }

        private void Count(DbCommand command)
        {
            Interlocked.Increment(ref _commandCount);
            var sql = command.CommandText;
            if (WriteCommand.IsMatch(sql))
                Interlocked.Increment(ref _writeCommandCount);
            if (sql.Contains("FOR UPDATE", StringComparison.OrdinalIgnoreCase) ||
                sql.Contains("FOR NO KEY UPDATE", StringComparison.OrdinalIgnoreCase))
                Interlocked.Increment(ref _exclusiveLockCount);
            if (sql.Contains("SELECT", StringComparison.OrdinalIgnoreCase) &&
                sql.Contains("\"BonusPuzzleAssignments\"", StringComparison.OrdinalIgnoreCase))
                Interlocked.Increment(ref _bonusAssignmentQueryCount);
            if (command.CommandText.Contains(
                    "SELECT",
                    StringComparison.OrdinalIgnoreCase) &&
                command.CommandText.Contains(
                    "\"Puzzles\"",
                    StringComparison.OrdinalIgnoreCase))
            {
                Interlocked.Increment(ref _queryCount);
                if (command.CommandText.Contains("\"DailyPuzzles\"", StringComparison.OrdinalIgnoreCase))
                    Interlocked.Increment(ref _assignmentQueryCount);
            }
        }
    }
}