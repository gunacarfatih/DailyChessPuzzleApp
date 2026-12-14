using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class RushHttpIntegrationTests
{
    [PostgresFact]
    public async Task Anonymous_stats_request_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var response = await client.GetAsync(
            "/api/rush/stats?durationSeconds=180");

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }

    [PostgresFact]
    public async Task Anonymous_history_request_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var response = await client.GetAsync(
            "/api/rush/history");

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }

    [PostgresFact]
    public async Task Guest_start_requires_client_id()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var response = await client.PostAsJsonAsync(
            "/api/rush/start",
            new { durationSeconds = 180 });

        Assert.Equal(
            HttpStatusCode.BadRequest,
            response.StatusCode);
    }

    [PostgresFact]
    public async Task Invalid_duration_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var response = await client.PostAsJsonAsync(
            "/api/rush/start?clientId=rush-test",
            new { durationSeconds = 60 });

        Assert.Equal(
            HttpStatusCode.BadRequest,
            response.StatusCode);
    }

    [PostgresFact]
    public async Task Empty_leaderboard_is_available_to_guest()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var response = await client.GetAsync(
            "/api/rush/leaderboard?durationSeconds=180");

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);

        using var json = JsonDocument.Parse(
            await response.Content.ReadAsStringAsync());

        Assert.Empty(json.RootElement
            .GetProperty("data")
            .GetProperty("entries")
            .EnumerateArray());
    }

    [PostgresFact]
    public async Task Invalid_leaderboard_period_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var response = await client.GetAsync(
            "/api/rush/leaderboard?period=yearly");

        Assert.Equal(
            HttpStatusCode.BadRequest,
            response.StatusCode);
    }

    [PostgresFact]
    public async Task Invalid_leaderboard_limit_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var response = await client.GetAsync(
            "/api/rush/leaderboard?limit=101");

        Assert.Equal(
            HttpStatusCode.BadRequest,
            response.StatusCode);
    }

    [PostgresFact]
    public async Task Invalid_country_code_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var response = await client.GetAsync(
            "/api/rush/leaderboard?country=TUR");

        Assert.Equal(
            HttpStatusCode.BadRequest,
            response.StatusCode);
    }
}