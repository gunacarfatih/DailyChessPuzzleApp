using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Social;
using DailyChessPuzzleApi.Settings;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class SocialHttpIntegrationTests
{
    private static readonly (string Method, string Path)[] Endpoints =
    [
        ("GET", "/api/social/users/search?query=test"),
        ("POST", "/api/social/users/relationship"),
        ("POST", "/api/social/users/presence"),
        ("POST", "/api/social/users/report"),
        ("POST", "/api/social/friend-requests"),
        ("GET", "/api/social/friend-requests/incoming"),
        ("GET", "/api/social/friend-requests/outgoing"),
        ("POST", "/api/social/friend-requests/11111111-1111-1111-1111-111111111111/accept"),
        ("POST", "/api/social/friend-requests/11111111-1111-1111-1111-111111111111/reject"),
        ("POST", "/api/social/friend-requests/11111111-1111-1111-1111-111111111111/cancel"),
        ("GET", "/api/social/friends"),
        ("POST", "/api/social/friends/remove"),
        ("GET", "/api/social/blocks"),
        ("POST", "/api/social/blocks"),
        ("POST", "/api/social/blocks/remove"),
        ("GET", "/api/social/privacy"),
        ("PUT", "/api/social/privacy"),
        ("GET", "/api/social/leaderboard?mode=daily")
    ];

    private static async Task<HttpResponseMessage> SendAsync(
        HttpClient client,
        string method,
        string path,
        string? token = null,
        object? body = null)
    {
        using var request = new HttpRequestMessage(
            new HttpMethod(method), path);

        if (token is not null)
        {
            request.Headers.Authorization =
                new AuthenticationHeaderValue(
                    "Bearer", token);
        }

        if (method is "POST" or "PUT")
        {
            request.Content = JsonContent.Create(
                body ?? new { });
        }

        return await client.SendAsync(request);
    }

    [PostgresFact]
    public async Task All_social_endpoints_require_authentication()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var root =
            new TestWebApplicationFactory(database);

        using var factory = root.WithWebHostBuilder(
            builder => builder.ConfigureTestServices(
                services => services.PostConfigure<SocialSettings>(
                    options => options.Enabled = true)));

        using var client = factory.CreateClient();

        foreach (var endpoint in Endpoints)
        {
            using var response = await SendAsync(
                client,
                endpoint.Method,
                endpoint.Path);

            Assert.True(
                response.StatusCode == HttpStatusCode.Unauthorized,
                $"{endpoint.Method} {endpoint.Path}: " +
                $"{response.StatusCode}");
        }
    }

    [PostgresFact]
    public async Task Invalid_token_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var root =
            new TestWebApplicationFactory(database);

        using var factory = root.WithWebHostBuilder(
            builder => builder.ConfigureTestServices(
                services => services.PostConfigure<SocialSettings>(
                    options => options.Enabled = true)));

        using var client = factory.CreateClient();

        using var response = await SendAsync(
            client,
            "GET",
            "/api/social/friends",
            "invalid-token");

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }

    [PostgresFact]
    public async Task Social_hub_requires_authentication()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var root =
            new TestWebApplicationFactory(database);

        using var factory = root.WithWebHostBuilder(
            builder => builder.ConfigureTestServices(
                services => services.PostConfigure<SocialSettings>(
                    options => options.Enabled = true)));

        using var client = factory.CreateClient();

        using var response = await client.PostAsync(
            "/hubs/social/negotiate?negotiateVersion=1",
            null);

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }

    [PostgresFact]
    public async Task Invalid_token_cannot_negotiate_social_hub()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var root =
            new TestWebApplicationFactory(database);

        using var factory = root.WithWebHostBuilder(
            builder => builder.ConfigureTestServices(
                services => services.PostConfigure<SocialSettings>(
                    options => options.Enabled = true)));

        using var client = factory.CreateClient();

        using var response = await SendAsync(
            client,
            "POST",
            "/hubs/social/negotiate?negotiateVersion=1",
            "invalid-token");

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }

    [PostgresFact]
    public async Task Query_token_is_not_accepted_on_social_rest_api()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var root =
            new TestWebApplicationFactory(database);

        using var factory = root.WithWebHostBuilder(
            builder => builder.ConfigureTestServices(
                services => services.PostConfigure<SocialSettings>(
                    options => options.Enabled = true)));

        using var client = factory.CreateClient();

        using var response = await client.GetAsync(
            "/api/social/friends?access_token=invalid-token");

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }
}