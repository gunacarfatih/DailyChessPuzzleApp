using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class MessagingHttpIntegrationTests
{
    [Theory]
    [InlineData("/api/messaging/conversations")]
    [InlineData("/api/messaging/unread")]
    [InlineData("/api/messaging/requests/incoming")]
    [InlineData("/api/messaging/requests/outgoing")]
    public async Task Anonymous_get_is_rejected(string path)
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var response = await client.GetAsync(path);

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }

    [Theory]
    [InlineData("messages")]
    [InlineData("receipts")]
    [InlineData("typing")]
    [InlineData("messages/sync")]
    public async Task Anonymous_conversation_access_is_rejected(
        string endpoint)
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var path =
            $"/api/messaging/conversations/{Guid.NewGuid()}/{endpoint}";

        using var response = await client.GetAsync(path);

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }

    [Fact]
    public async Task Anonymous_message_send_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var path =
            $"/api/messaging/conversations/{Guid.NewGuid()}/messages";

        using var response = await client.PostAsJsonAsync(
            path,
            new
            {
                clientMessageId = Guid.NewGuid(),
                content = "Unauthorized"
            });

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }

    [Fact]
    public async Task Invalid_bearer_token_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        client.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue(
                "Bearer", "invalid-token");

        using var response = await client.GetAsync(
            "/api/messaging/conversations");

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }

    [Fact]
    public async Task Rest_endpoint_rejects_query_token()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var response = await client.GetAsync(
            "/api/messaging/unread?access_token=invalid");

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }
}