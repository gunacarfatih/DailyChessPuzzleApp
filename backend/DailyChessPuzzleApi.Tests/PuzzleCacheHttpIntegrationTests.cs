using System.Data.Common;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using DailyChessPuzzleApi.DTOs.Auth;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Services.Interfaces;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class PuzzleCacheHttpIntegrationTests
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
            client, user, $"hint?sessionId={sessionId}");

        Assert.True(
            hint.GetProperty("usedHint").GetBoolean());

        Assert.Equal("e7",
            hint.GetProperty("hintSquare").GetString());

        Assert.Equal(0, counter.QueryCount);

        await using var context = database.CreateContext();

        var session = await context.PuzzleGameSessions
            .SingleAsync(x => x.Id == sessionId);

        Assert.Equal(1, session.WrongMoves);
        Assert.True(session.UsedHint);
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
            client, user, $"hint?sessionId={sessionId}");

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

        var hint = await PostAsync(
            client, user, "bonus/hint");

        Assert.True(
            hint.GetProperty("usedHint").GetBoolean());

        Assert.Equal("e7",
            hint.GetProperty("hintSquare").GetString());

        Assert.Equal(0, counter.QueryCount);

        await using var context = database.CreateContext();

        var assignment = await context.BonusPuzzleAssignments
            .SingleAsync(x => x.UserId == user.UserId);

        Assert.Equal(1, assignment.WrongMoves);
        Assert.True(assignment.UsedHint);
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
            client, user, "bonus/hint");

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

        public int AssignmentQueryCount => Volatile.Read(ref _assignmentQueryCount);

        public int QueryCount =>
            Volatile.Read(ref _queryCount);

        public void Reset()
        {
            Interlocked.Exchange(ref _queryCount, 0);
            Interlocked.Exchange(ref _assignmentQueryCount, 0);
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

        private void Count(DbCommand command)
        {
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