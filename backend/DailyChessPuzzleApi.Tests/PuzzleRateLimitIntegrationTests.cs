using System.Net;
using System.Security.Claims;
using DailyChessPuzzleApi.Extensions;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class PuzzleRateLimitIntegrationTests
{
    [Theory]
    [InlineData("puzzle-read", 60)]
    [InlineData("puzzle-write", 60)]
    [InlineData("puzzle-move", 30)]
    [InlineData("leaderboard", 30)]
    public async Task Different_users_on_same_ip_have_independent_limits(
        string policy, int limit)
    {
        await using var app = await CreateAppAsync(policy);

        using var client = app.GetTestClient();

        await ExhaustAsync(client, limit, "1", "192.0.2.10");

        Assert.Equal(
            HttpStatusCode.OK,
            await SendAsync(client, "2", "192.0.2.10"));
    }

    [Theory]
    [InlineData("puzzle-read", 60)]
    [InlineData("puzzle-write", 60)]
    [InlineData("puzzle-move", 30)]
    [InlineData("leaderboard", 30)]
    public async Task Same_user_on_different_ips_shares_limit(
        string policy, int limit)
    {
        await using var app = await CreateAppAsync(policy);

        using var client = app.GetTestClient();

        await ExhaustAsync(client, limit, "1", "192.0.2.10");

        Assert.Equal(
            HttpStatusCode.TooManyRequests,
            await SendAsync(client, "1", "192.0.2.20"));
    }

    [Theory]
    [InlineData("puzzle-read", 60)]
    [InlineData("puzzle-write", 60)]
    [InlineData("puzzle-move", 30)]
    [InlineData("leaderboard", 30)]
    public async Task Anonymous_users_are_limited_by_ip(
        string policy, int limit)
    {
        await using var app = await CreateAppAsync(policy);

        using var client = app.GetTestClient();

        await ExhaustAsync(client, limit, null, "192.0.2.10");

        Assert.Equal(
            HttpStatusCode.OK,
            await SendAsync(client, null, "192.0.2.20"));

        Assert.Equal(
            HttpStatusCode.OK,
            await SendAsync(client, "1", "192.0.2.10"));
    }

    [Theory]
    [InlineData("auth-register", 5)]
    [InlineData("auth-login", 10)]
    public async Task Authentication_policies_remain_ip_based(
        string policy, int limit)
    {
        await using var app = await CreateAppAsync(policy);

        using var client = app.GetTestClient();

        await ExhaustAsync(client, limit, "1", "192.0.2.10");

        Assert.Equal(
            HttpStatusCode.TooManyRequests,
            await SendAsync(client, "2", "192.0.2.10"));

        Assert.Equal(
            HttpStatusCode.OK,
            await SendAsync(client, null, "192.0.2.20"));
    }

    private static async Task<WebApplication> CreateAppAsync(
        string policy)
    {
        var builder = WebApplication.CreateBuilder();

        builder.WebHost.UseTestServer();

        builder.Services.AddApplicationRateLimiting();

        var app = builder.Build();

        app.Use(async (context, next) =>
        {
            context.Connection.RemoteIpAddress = IPAddress.Parse(
                context.Request.Headers["X-Test-IP"].ToString());

            var userId =
                context.Request.Headers["X-Test-User"].ToString();

            if (!string.IsNullOrWhiteSpace(userId))
            {
                context.User = new ClaimsPrincipal(
                    new ClaimsIdentity(
                        new[]
                        {
                            new Claim(
                                ClaimTypes.NameIdentifier,
                                userId)
                        },
                        "TestAuthentication"));
            }

            await next(context);
        });

        app.UseRouting();
        app.UseRateLimiter();

        app.MapGet("/test", () => Results.Ok())
            .RequireRateLimiting(policy);

        await app.StartAsync();

        return app;
    }

    private static async Task ExhaustAsync(
        HttpClient client,
        int limit,
        string? userId,
        string ip)
    {
        for (var i = 0; i < limit; i++)
        {
            Assert.Equal(
                HttpStatusCode.OK,
                await SendAsync(client, userId, ip));
        }

        Assert.Equal(
            HttpStatusCode.TooManyRequests,
            await SendAsync(client, userId, ip));
    }

    private static async Task<HttpStatusCode> SendAsync(
        HttpClient client,
        string? userId,
        string ip)
    {
        using var request =
            new HttpRequestMessage(HttpMethod.Get, "/test");

        request.Headers.Add("X-Test-IP", ip);

        if (userId is not null)
        {
            request.Headers.Add("X-Test-User", userId);
        }

        using var response = await client.SendAsync(request);

        return response.StatusCode;
    }
}