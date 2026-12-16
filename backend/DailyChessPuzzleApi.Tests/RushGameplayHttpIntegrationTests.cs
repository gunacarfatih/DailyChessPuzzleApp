using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Rush;
using DailyChessPuzzleApi.Services.Rush;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class RushGameplayHttpIntegrationTests
{
    private static async Task SeedPuzzlesAsync(
        PostgresTestDatabase database)
    {
        await using var context = database.CreateContext();

        for (var i = 0; i < 10; i++)
        {
            context.Puzzles.Add(new Puzzle
            {
                LichessPuzzleId = $"rush{i:D4}",
                Fen = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
                Moves = "e2e4 e7e5",
                Rating = 900,
                Popularity = 90,
                Themes = "opening",
                IsActive = true
            });
        }

        await context.SaveChangesAsync();
    }

    private static async Task<JsonElement> ReadAsync(
        HttpResponseMessage response)
    {
        var body = await response.Content.ReadAsStringAsync();

        Assert.True(response.IsSuccessStatusCode, body);

        using var json = JsonDocument.Parse(body);

        return json.RootElement.GetProperty("data").Clone();
    }

    private static async Task<JsonElement> StartAsync(
        HttpClient client,
        string owner)
    {
        using var response = await client.PostAsJsonAsync(
            $"/api/rush/start?clientId={owner}",
            new { durationSeconds = 180 });

        return await ReadAsync(response);
    }

    private static async Task<JsonElement> MoveAsync(
        HttpClient client,
        string owner,
        JsonElement session,
        string move,
        Guid operationId)
    {
        var sessionId = session.GetProperty("sessionId").GetGuid();

        using var response = await client.PostAsJsonAsync(
            $"/api/rush/{sessionId}/move?clientId={owner}",
            new
            {
                operationId,
                puzzleId = session.GetProperty("puzzle")
                    .GetProperty("puzzleId").GetInt32(),
                version = session.GetProperty("version").GetInt64(),
                move
            });

        return await ReadAsync(response);
    }

    [PostgresRedisFact]
    public async Task Guest_abandon_is_owner_only_and_idempotent()
    {
        await using var database = await PostgresTestDatabase.CreateMigratedAsync();
        await using var redis = await RedisTestDatabase.CreateAsync();
        await SeedPuzzlesAsync(database);
        using var factory = new TestWebApplicationFactory(database, RedisTestDatabase.ConnectionString);
        using var client = factory.CreateClient();
        var owner = Guid.NewGuid().ToString("N");
        var session = await StartAsync(client, owner);
        var id = session.GetProperty("sessionId").GetGuid();
        var url = $"/api/rush/{id}/abandon?clientId=";
        using var denied = await client.PostAsync(url + Guid.NewGuid().ToString("N"), null);
        Assert.Equal(HttpStatusCode.NotFound, denied.StatusCode);
        for (var i = 0; i < 2; i++)
        {
            using var response = await client.PostAsync(url + owner, null);
            Assert.Equal(5, (await ReadAsync(response)).GetProperty("status").GetInt32());
        }
        Assert.NotEqual(id, (await StartAsync(client, owner)).GetProperty("sessionId").GetGuid());
        await using var context = database.CreateContext();
        Assert.False(await context.RushResults.AnyAsync());
    }

    [PostgresRedisFact]
    public async Task Guest_correct_move_increases_score()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var redis =
            await RedisTestDatabase.CreateAsync();

        await SeedPuzzlesAsync(database);

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var client = factory.CreateClient();

        var owner = Guid.NewGuid().ToString("N");

        var session = await StartAsync(client, owner);

        Assert.Equal(0, session.GetProperty("score").GetInt32());

        var next = await MoveAsync(
            client, owner, session, "e7e5", Guid.NewGuid());

        Assert.Equal(1, next.GetProperty("score").GetInt32());
        Assert.True(next.GetProperty("puzzleSolved").GetBoolean());

        Assert.NotEqual(
            session.GetProperty("puzzle")
                .GetProperty("puzzleId").GetInt32(),
            next.GetProperty("puzzle")
                .GetProperty("puzzleId").GetInt32());
    }

    [PostgresRedisFact]
    public async Task Duplicate_move_does_not_increase_score_twice()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var redis =
            await RedisTestDatabase.CreateAsync();

        await SeedPuzzlesAsync(database);

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var client = factory.CreateClient();

        var owner = Guid.NewGuid().ToString("N");
        var session = await StartAsync(client, owner);
        var operationId = Guid.NewGuid();

        var first = await MoveAsync(
            client, owner, session, "e7e5", operationId);

        var duplicate = await MoveAsync(
            client, owner, session, "e7e5", operationId);

        Assert.Equal(1, first.GetProperty("score").GetInt32());
        Assert.Equal(1, duplicate.GetProperty("score").GetInt32());

        Assert.Equal(
            first.GetProperty("version").GetInt64(),
            duplicate.GetProperty("version").GetInt64());
    }

    [PostgresRedisFact]
    public async Task Three_wrong_moves_end_guest_session()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var redis =
            await RedisTestDatabase.CreateAsync();

        await SeedPuzzlesAsync(database);

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var client = factory.CreateClient();

        var owner = Guid.NewGuid().ToString("N");
        var session = await StartAsync(client, owner);

        for (var i = 1; i <= 3; i++)
        {
            session = await MoveAsync(
                client, owner, session, "a7a6", Guid.NewGuid());

            Assert.Equal(
                i, session.GetProperty("wrongMoves").GetInt32());

            Assert.Equal(
                0, session.GetProperty("score").GetInt32());
        }

        var sessionId = session.GetProperty("sessionId").GetGuid();

        await using var scope =
            factory.Services.CreateAsyncScope();

        var store = scope.ServiceProvider
            .GetRequiredService<IRushSessionStore>();

        var stored = await store.GetAsync(sessionId);

        Assert.NotNull(stored);
        Assert.Equal(
            RushSessionStatus.WrongMoveLimitReached,
            stored.Status);

        await using var context = database.CreateContext();

        Assert.False(await context.RushResults
            .AnyAsync(x => x.SessionId == sessionId));
    }

    [PostgresRedisFact]
    public async Task Guest_cannot_access_another_guest_session()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var redis =
            await RedisTestDatabase.CreateAsync();

        await SeedPuzzlesAsync(database);

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var client = factory.CreateClient();

        var owner = Guid.NewGuid().ToString("N");
        var stranger = Guid.NewGuid().ToString("N");

        var session = await StartAsync(client, owner);
        var id = session.GetProperty("sessionId").GetGuid();

        using var response = await client.GetAsync(
            $"/api/rush/{id}?clientId={stranger}");

        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }

    [PostgresRedisFact]
    public async Task Repeated_start_resumes_active_session()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var redis =
            await RedisTestDatabase.CreateAsync();

        await SeedPuzzlesAsync(database);

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var client = factory.CreateClient();

        var owner = Guid.NewGuid().ToString("N");

        var first = await StartAsync(client, owner);
        var second = await StartAsync(client, owner);

        Assert.Equal(
            first.GetProperty("sessionId").GetGuid(),
            second.GetProperty("sessionId").GetGuid());

        Assert.Equal(
            first.GetProperty("deadlineUtc").GetString(),
            second.GetProperty("deadlineUtc").GetString());
    }
}