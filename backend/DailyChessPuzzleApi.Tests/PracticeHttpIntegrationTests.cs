using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Practice;
using Microsoft.Extensions.Configuration;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class PracticeHttpIntegrationTests
{
    private static Dictionary<string, string?> Settings(
        bool enabled)
        => new()
        {
            ["Practice:Enabled"] = enabled.ToString(),
            ["GameSession:KeyPrefix"] =
                $"practice-http-{Guid.NewGuid():N}"
        };

    [PostgresRedisFact]
    public async Task Disabled_feature_returns_service_unavailable()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var configured = factory.WithWebHostBuilder(
            builder => builder.ConfigureAppConfiguration(
                (_, config) =>
                    config.AddInMemoryCollection(
                        Settings(false))));

        using var client = configured.CreateClient();

        using var response = await client.GetAsync(
            "/api/practice/themes");

        Assert.Equal(
            HttpStatusCode.ServiceUnavailable,
            response.StatusCode);
    }

    [PostgresRedisFact]
    public async Task Enabled_feature_returns_theme_catalog()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var configured = factory.WithWebHostBuilder(
            builder => builder.ConfigureAppConfiguration(
                (_, config) =>
                    config.AddInMemoryCollection(
                        Settings(true))));

        using var client = configured.CreateClient();

        using var response = await client.GetAsync(
            "/api/practice/themes");

        Assert.Equal(
            HttpStatusCode.OK,
            response.StatusCode);

        using var json = JsonDocument.Parse(
            await response.Content.ReadAsStringAsync());

        var data = json.RootElement.GetProperty("data");

        Assert.Equal(JsonValueKind.Array, data.ValueKind);

        Assert.Contains(
            data.EnumerateArray(),
            item => item.GetString() == "fork");
    }

    [PostgresRedisFact]
    public async Task Guest_cannot_access_personal_statistics()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var configured = factory.WithWebHostBuilder(
            builder => builder.ConfigureAppConfiguration(
                (_, config) =>
                    config.AddInMemoryCollection(
                        Settings(true))));

        using var client = configured.CreateClient();

        foreach (var path in new[]
        {
            "/api/practice/stats",
            "/api/practice/stats/themes",
            "/api/practice/stats/insights",
            "/api/practice/history"
        })
        {
            using var response = await client.GetAsync(path);

            Assert.Equal(
                HttpStatusCode.Unauthorized,
                response.StatusCode);
        }
    }

    [PostgresRedisFact]
    public async Task Guest_start_requires_client_id()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var configured = factory.WithWebHostBuilder(
            builder => builder.ConfigureAppConfiguration(
                (_, config) =>
                    config.AddInMemoryCollection(
                        Settings(true))));

        using var client = configured.CreateClient();

        using var response = await client.PostAsJsonAsync(
            "/api/practice/start",
            new { themes = Array.Empty<string>() });

        Assert.Equal(
            HttpStatusCode.BadRequest,
            response.StatusCode);
    }

    [PostgresRedisFact]
    public async Task Invalid_access_token_cannot_fall_back_to_guest()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var configured = factory.WithWebHostBuilder(
            builder => builder.ConfigureAppConfiguration(
                (_, config) =>
                    config.AddInMemoryCollection(
                        Settings(true))));

        using var client = configured.CreateClient();

        client.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue(
                "Bearer", "invalid-token");

        using var response = await client.PostAsJsonAsync(
            "/api/practice/start?clientId=guest-test",
            new { themes = Array.Empty<string>() });

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }

    [PostgresRedisFact]
    public async Task Unknown_theme_returns_bad_request()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var configured = factory.WithWebHostBuilder(
            builder => builder.ConfigureAppConfiguration(
                (_, config) =>
                    config.AddInMemoryCollection(
                        Settings(true))));

        using var client = configured.CreateClient();

        using var response = await client.PostAsJsonAsync(
            "/api/practice/start?clientId=guest-test",
            new { themes = new[] { "invalidTheme" } });

        Assert.Equal(
            HttpStatusCode.BadRequest,
            response.StatusCode);
    }

    [PostgresRedisFact]
    public async Task Invalid_difficulty_returns_bad_request()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var configured = factory.WithWebHostBuilder(
            builder => builder.ConfigureAppConfiguration(
                (_, config) =>
                    config.AddInMemoryCollection(
                        Settings(true))));

        using var client = configured.CreateClient();

        using var response = await client.PostAsJsonAsync(
            "/api/practice/start?clientId=guest-test",
            new
            {
                difficulty = 999,
                themes = Array.Empty<string>()
            });

        Assert.Equal(
            HttpStatusCode.BadRequest,
            response.StatusCode);
    }

    [PostgresRedisFact]
    public async Task Empty_pool_returns_not_found()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var configured = factory.WithWebHostBuilder(
            builder => builder.ConfigureAppConfiguration(
                (_, config) =>
                    config.AddInMemoryCollection(
                        Settings(true))));

        using var client = configured.CreateClient();

        using var response = await client.PostAsJsonAsync(
            "/api/practice/start?clientId=guest-test",
            new { themes = Array.Empty<string>() });

        Assert.Equal(
            HttpStatusCode.NotFound,
            response.StatusCode);
    }

    [PostgresRedisFact]
    public async Task Unknown_session_returns_not_found()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var configured = factory.WithWebHostBuilder(
            builder => builder.ConfigureAppConfiguration(
                (_, config) =>
                    config.AddInMemoryCollection(
                        Settings(true))));

        using var client = configured.CreateClient();

        using var response = await client.GetAsync(
            $"/api/practice/{Guid.NewGuid()}?clientId=guest-test");

        Assert.Equal(
            HttpStatusCode.NotFound,
            response.StatusCode);
    }

    [PostgresRedisFact]
    public async Task Guest_session_is_private_and_hides_solution()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using (var context = database.CreateContext())
        {
            context.Puzzles.Add(new Puzzle
            {
                LichessPuzzleId = "pr001",
                Fen = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
                Moves = "e2e4 e7e5 g1f3 b8c6",
                Rating = 1400,
                Themes = "fork",
                IsActive = true
            });

            await context.SaveChangesAsync();
        }

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var configured = factory.WithWebHostBuilder(
            builder => builder.ConfigureAppConfiguration(
                (_, config) =>
                    config.AddInMemoryCollection(
                        Settings(true))));

        using var client = configured.CreateClient();

        var owner = Guid.NewGuid().ToString("N");
        var other = Guid.NewGuid().ToString("N");

        using var response = await client.PostAsJsonAsync(
            $"/api/practice/start?clientId={owner}",
            new { themes = new[] { "fork" } });

        var body = await response.Content.ReadAsStringAsync();

        Assert.True(
            response.StatusCode == HttpStatusCode.OK,
            body);

        using var json = JsonDocument.Parse(body);

        var data = json.RootElement.GetProperty("data");

        var sessionId =
            data.GetProperty("sessionId").GetGuid();

        var puzzle = data.GetProperty("puzzle");

        var playedMoves = puzzle
            .GetProperty("playedMoves");

        Assert.Equal(1, playedMoves.GetArrayLength());

        Assert.Equal(
            "e2e4", playedMoves[0].GetString());

        Assert.DoesNotContain("e7e5", body);
        Assert.DoesNotContain("b8c6", body);

        using var ownerResponse = await client.GetAsync(
            $"/api/practice/{sessionId}?clientId={owner}");

        Assert.Equal(
            HttpStatusCode.OK,
            ownerResponse.StatusCode);

        using var otherResponse = await client.GetAsync(
            $"/api/practice/{sessionId}?clientId={other}");

        Assert.Equal(
            HttpStatusCode.NotFound,
            otherResponse.StatusCode);
    }
}