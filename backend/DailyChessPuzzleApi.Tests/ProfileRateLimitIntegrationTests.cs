
using System.Net;
using System.Net.Http.Headers;
using System.Text.Json;

using DailyChessPuzzleApi.DTOs.Auth;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services.Interfaces;

using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class ProfileRateLimitIntegrationTests
{
    private const int PermitLimit = 60;

    private const string Password = "a-strong-password";

    private const string ProfilePath = "/api/profile";

    private const string HistoryPath = "/api/profile/history";

    private const string WatchPath = "/api/profile/history/1/watch";

    [PostgresFact]
    public async Task Sixty_first_profile_request_is_rate_limited()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var login = await SeedLoginAsync(
            database, factory);

        await ConsumeRequestsAsync(
            client,
            login.AccessToken,
            ProfilePath,
            PermitLimit,
            HttpStatusCode.OK);

        using var limited = await SendAsync(
            client,
            ProfilePath,
            login.AccessToken);

        await AssertRateLimitedAsync(limited);
    }

    [PostgresFact]
    public async Task Profile_endpoints_share_the_same_rate_limit()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var login = await SeedLoginAsync(
            database, factory);

        await ConsumeRequestsAsync(
            client,
            login.AccessToken,
            ProfilePath,
            20,
            HttpStatusCode.OK);

        await ConsumeRequestsAsync(
            client,
            login.AccessToken,
            HistoryPath,
            20,
            HttpStatusCode.OK);

        // Missing attempts still consume rate-limit permits.
        await ConsumeRequestsAsync(
            client,
            login.AccessToken,
            WatchPath,
            20,
            HttpStatusCode.NotFound);

        foreach (var path in new[]
        {
            ProfilePath,
            HistoryPath,
            WatchPath
        })
        {
            using var limited = await SendAsync(
                client,
                path,
                login.AccessToken);

            await AssertRateLimitedAsync(limited);
        }
    }

    [PostgresFact]
    public async Task Rate_limits_are_independent_for_different_users()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var owner = await SeedLoginAsync(
            database, factory, "owner");

        var other = await SeedLoginAsync(
            database, factory, "other");

        await ConsumeRequestsAsync(
            client,
            owner.AccessToken,
            HistoryPath,
            PermitLimit,
            HttpStatusCode.OK);

        using (var limited = await SendAsync(
            client,
            HistoryPath,
            owner.AccessToken))
        {
            await AssertRateLimitedAsync(limited);
        }

        await ConsumeRequestsAsync(
            client,
            other.AccessToken,
            HistoryPath,
            PermitLimit,
            HttpStatusCode.OK);

        using var otherLimited = await SendAsync(
            client,
            HistoryPath,
            other.AccessToken);

        await AssertRateLimitedAsync(otherLimited);
    }

    [PostgresFact]
    public async Task Different_tokens_for_same_user_share_rate_limit()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var first = await SeedLoginAsync(
            database, factory);

        await ConsumeRequestsAsync(
            client,
            first.AccessToken,
            HistoryPath,
            30,
            HttpStatusCode.OK);

        // Obtain a distinct token without changing user identity.
        await using (var context = database.CreateContext())
        {
            var user = await context.Users.SingleAsync(
                x => x.Id == first.UserId);

            user.TokenVersion++;

            await context.SaveChangesAsync();
        }

        var second = await LoginAsync(factory);

        Assert.Equal(
            first.UserId,
            second.UserId);

        Assert.NotEqual(
            first.AccessToken,
            second.AccessToken);

        await ConsumeRequestsAsync(
            client,
            second.AccessToken,
            HistoryPath,
            30,
            HttpStatusCode.OK);

        using var limited = await SendAsync(
            client,
            HistoryPath,
            second.AccessToken);

        await AssertRateLimitedAsync(limited);
    }

    [PostgresFact]
    public async Task Anonymous_requests_are_rate_limited()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        await ConsumeRequestsAsync(
            client,
            token: null,
            ProfilePath,
            PermitLimit,
            HttpStatusCode.Unauthorized);

        using var limited = await SendAsync(
            client,
            ProfilePath,
            token: null);

        await AssertRateLimitedAsync(limited);
    }

    [PostgresFact]
    public async Task Anonymous_rate_limit_does_not_block_authenticated_user()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var login = await SeedLoginAsync(
            database, factory);

        await ConsumeRequestsAsync(
            client,
            token: null,
            HistoryPath,
            PermitLimit,
            HttpStatusCode.Unauthorized);

        using (var limited = await SendAsync(
            client,
            HistoryPath,
            token: null))
        {
            await AssertRateLimitedAsync(limited);
        }

        using var authenticated = await SendAsync(
            client,
            ProfilePath,
            login.AccessToken);

        Assert.Equal(
            HttpStatusCode.OK,
            authenticated.StatusCode);
    }

    [PostgresFact]
    public async Task Rate_limit_response_uses_standard_error_envelope()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var login = await SeedLoginAsync(
            database, factory);

        await ConsumeRequestsAsync(
            client,
            login.AccessToken,
            HistoryPath,
            PermitLimit,
            HttpStatusCode.OK);

        const string correlationId =
            "profile-rate-limit-test";

        using var limited = await SendAsync(
            client,
            HistoryPath,
            login.AccessToken,
            correlationId);

        await AssertRateLimitedAsync(limited);

        Assert.True(
            limited.Headers.TryGetValues(
                "X-Correlation-ID",
                out var values));

        Assert.Equal(
            correlationId,
            Assert.Single(values!));

        using var json = JsonDocument.Parse(
            await limited.Content.ReadAsStringAsync());

        Assert.Equal(
            correlationId,
            json.RootElement
                .GetProperty("traceId")
                .GetString());

        Assert.True(
            json.RootElement
                .GetProperty("timestamp")
                .TryGetDateTimeOffset(out _));
    }

    [PostgresFact]
    public async Task Rate_limit_rejection_does_not_revoke_user_session()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var login = await SeedLoginAsync(
            database, factory);

        int originalTokenVersion;

        await using (var context = database.CreateContext())
        {
            originalTokenVersion = await context.Users
                .Where(x => x.Id == login.UserId)
                .Select(x => x.TokenVersion)
                .SingleAsync();

            Assert.True(
                await context.RefreshTokens.AnyAsync(
                    x => x.UserId == login.UserId));
        }

        await ConsumeRequestsAsync(
            client,
            login.AccessToken,
            HistoryPath,
            PermitLimit,
            HttpStatusCode.OK);

        using (var limited = await SendAsync(
            client,
            HistoryPath,
            login.AccessToken))
        {
            await AssertRateLimitedAsync(limited);
        }

        await using (var context = database.CreateContext())
        {
            var user = await context.Users
                .AsNoTracking()
                .SingleAsync(x => x.Id == login.UserId);

            Assert.Equal(
                originalTokenVersion,
                user.TokenVersion);

            Assert.True(
                await context.RefreshTokens.AnyAsync(
                    x => x.UserId == login.UserId));
        }

        // A separate test host has a fresh rate limiter.
        // The original access token must still authenticate.
        using var independentFactory =
            new TestWebApplicationFactory(database);

        using var independentClient =
            independentFactory.CreateClient();

        using var accepted = await SendAsync(
            independentClient,
            ProfilePath,
            login.AccessToken);

        Assert.Equal(
            HttpStatusCode.OK,
            accepted.StatusCode);
    }

    // ---------------------------------------------------------
    // HELPERS
    // ---------------------------------------------------------

    private static async Task ConsumeRequestsAsync(
        HttpClient client,
        string? token,
        string path,
        int count,
        HttpStatusCode expectedStatus)
    {
        for (var index = 0; index < count; index++)
        {
            using var response = await SendAsync(
                client,
                path,
                token);

            Assert.True(
                response.StatusCode == expectedStatus,
                $"Request {index + 1}/{count} to {path}. " +
                $"Expected {(int)expectedStatus}, " +
                $"received {(int)response.StatusCode}. " +
                await response.Content.ReadAsStringAsync());
        }
    }

    private static async Task AssertRateLimitedAsync(
        HttpResponseMessage response)
    {
        Assert.Equal(
            HttpStatusCode.TooManyRequests,
            response.StatusCode);

        Assert.Equal(
            "application/json",
            response.Content.Headers.ContentType?.MediaType);

        using var json = JsonDocument.Parse(
            await response.Content.ReadAsStringAsync());

        var root = json.RootElement;

        Assert.False(
            root.GetProperty("success").GetBoolean());

        Assert.Equal(
            429,
            root.GetProperty("status").GetInt32());

        Assert.Equal(
            "RATE_LIMIT_EXCEEDED",
            root.GetProperty("errorCode").GetString());

        Assert.Equal(
            JsonValueKind.Null,
            root.GetProperty("data").ValueKind);

        Assert.False(
            string.IsNullOrWhiteSpace(
                root.GetProperty("message").GetString()));

        Assert.False(
            string.IsNullOrWhiteSpace(
                root.GetProperty("traceId").GetString()));
    }

    private static async Task<HttpResponseMessage> SendAsync(
        HttpClient client,
        string path,
        string? token,
        string? correlationId = null)
    {
        using var request = new HttpRequestMessage(
            HttpMethod.Get,
            path);

        if (!string.IsNullOrWhiteSpace(token))
        {
            request.Headers.Authorization =
                new AuthenticationHeaderValue(
                    "Bearer",
                    token);
        }

        if (!string.IsNullOrWhiteSpace(correlationId))
        {
            request.Headers.Add(
                "X-Correlation-ID",
                correlationId);
        }

        return await client.SendAsync(request);
    }

    private static async Task<AuthResponse> SeedLoginAsync(
        PostgresTestDatabase database,
        TestWebApplicationFactory factory,
        string suffix = "owner")
    {
        await using (var context = database.CreateContext())
        {
            var user = new User
            {
                Username = $"rate-limit-{suffix}",
                FirstName = "Rate",
                LastName = "Limit",
                Email = $"rate-limit-{suffix}@example.test",
                EmailVerified = true,
                CreatedAtUtc = DateTime.UtcNow
            };

            user.PasswordHash =
                new PasswordHasher<User>()
                    .HashPassword(user, Password);

            context.Users.Add(user);

            await context.SaveChangesAsync();
        }

        return await LoginAsync(factory, suffix);
    }

    private static async Task<AuthResponse> LoginAsync(
        TestWebApplicationFactory factory,
        string suffix = "owner")
    {
        await using var scope =
            factory.Services.CreateAsyncScope();

        var service = scope.ServiceProvider
            .GetRequiredService<IAuthService>();

        return await service.LoginAsync(
            new LoginRequest
            {
                Email = $"rate-limit-{suffix}@example.test",
                Password = Password
            },
            CancellationToken.None);
    }
}
