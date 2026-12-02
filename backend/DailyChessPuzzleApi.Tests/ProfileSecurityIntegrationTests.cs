
using System.IdentityModel.Tokens.Jwt;
using System.Net;
using System.Net.Http.Headers;
using System.Security.Claims;
using System.Text;
using System.Text.Json;

using DailyChessPuzzleApi.DTOs.Auth;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services.Interfaces;

using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.IdentityModel.Tokens;

using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class ProfileSecurityIntegrationTests
{
    private const string Password = "a-strong-password";

    private static readonly string[] ProtectedPaths =
    [
        "/api/profile",
        "/api/profile/history",
        "/api/profile/history/1/watch"
    ];

    [PostgresFact]
    public Task Malformed_token_is_rejected() =>
        AssertInvalidTokenAsync(_ => "invalid-jwt-token");

    [PostgresFact]
    public Task Expired_token_is_rejected() =>
        AssertInvalidTokenAsync(userId =>
            CreateToken(
                userId.ToString(),
                expiresAtUtc: DateTime.UtcNow.AddMinutes(-5)));

    [PostgresFact]
    public Task Not_yet_valid_token_is_rejected() =>
        AssertInvalidTokenAsync(userId =>
            CreateToken(
                userId.ToString(),
                notBeforeUtc: DateTime.UtcNow.AddMinutes(5)));

    [PostgresFact]
    public Task Incorrect_signature_is_rejected() =>
        AssertInvalidTokenAsync(userId =>
            CreateToken(
                userId.ToString(),
                secret: new string('z', 64)));

    [PostgresFact]
    public Task Unsigned_token_is_rejected() =>
        AssertInvalidTokenAsync(userId =>
            CreateToken(
                userId.ToString(),
                signed: false));

    [PostgresFact]
    public Task Incorrect_issuer_is_rejected() =>
        AssertInvalidTokenAsync(userId =>
            CreateToken(
                userId.ToString(),
                issuer: "invalid-issuer"));

    [PostgresFact]
    public Task Incorrect_audience_is_rejected() =>
        AssertInvalidTokenAsync(userId =>
            CreateToken(
                userId.ToString(),
                audience: "invalid-audience"));

    [PostgresFact]
    public Task Missing_user_id_claim_is_rejected() =>
        AssertInvalidTokenAsync(_ =>
            CreateToken(userId: null));

    [PostgresFact]
    public Task Invalid_user_id_claim_is_rejected() =>
        AssertInvalidTokenAsync(_ =>
            CreateToken(userId: "invalid-user-id"));

    [PostgresFact]
    public Task Zero_user_id_claim_is_rejected() =>
        AssertInvalidTokenAsync(_ =>
            CreateToken(userId: "0"));

    [PostgresFact]
    public Task Missing_token_version_is_rejected() =>
        AssertInvalidTokenAsync(userId =>
            CreateToken(
                userId.ToString(),
                tokenVersion: null));

    [PostgresFact]
    public Task Invalid_token_version_is_rejected() =>
        AssertInvalidTokenAsync(userId =>
            CreateToken(
                userId.ToString(),
                tokenVersion: "invalid-version"));

    [PostgresFact]
    public async Task Revoked_token_cannot_access_profile_endpoints()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var login = await SeedLoginAsync(database, factory);

        await AssertAuthorizedAsync(
            client,
            "/api/profile",
            login.AccessToken);

        await using (var context = database.CreateContext())
        {
            var user = await context.Users.SingleAsync(
                x => x.Id == login.UserId);

            user.TokenVersion++;

            await context.SaveChangesAsync();
        }

        await AssertAllEndpointsRejectedAsync(
            client,
            login.AccessToken);

        var newLogin = await LoginAsync(factory);

        await AssertAuthorizedAsync(
            client,
            "/api/profile",
            newLogin.AccessToken);

        await AssertAuthorizedAsync(
            client,
            "/api/profile/history",
            newLogin.AccessToken);
    }

    [PostgresFact]
    public async Task Deleted_user_cannot_access_profile_endpoints()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var login = await SeedLoginAsync(database, factory);

        await AssertAuthorizedAsync(
            client,
            "/api/profile",
            login.AccessToken);

        await using (var context = database.CreateContext())
        {
            var user = await context.Users.SingleAsync(
                x => x.Id == login.UserId);

            context.Users.Remove(user);

            await context.SaveChangesAsync();
        }

        await AssertAllEndpointsRejectedAsync(
            client,
            login.AccessToken);
    }

    [PostgresFact]
    public async Task Valid_token_can_access_profile_endpoints()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var login = await SeedLoginAsync(database, factory);

        await AssertAuthorizedAsync(
            client,
            "/api/profile",
            login.AccessToken);

        await AssertAuthorizedAsync(
            client,
            "/api/profile/history",
            login.AccessToken);

        // No puzzle attempt exists for this user.
        // Authentication succeeds, but the resource is absent.
        using var response = await SendAsync(
            client,
            "/api/profile/history/1/watch",
            login.AccessToken);

        Assert.Equal(
            HttpStatusCode.NotFound,
            response.StatusCode);

        using var json = JsonDocument.Parse(
            await response.Content.ReadAsStringAsync());

        Assert.False(
            json.RootElement
                .GetProperty("success")
                .GetBoolean());

        Assert.Equal(
            "PROFILE_ATTEMPT_NOT_FOUND",
            json.RootElement
                .GetProperty("errorCode")
                .GetString());
    }

    private static async Task AssertInvalidTokenAsync(
        Func<int, string> tokenFactory)
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var login = await SeedLoginAsync(database, factory);

        // Establish that the seeded user and real token work.
        await AssertAuthorizedAsync(
            client,
            "/api/profile",
            login.AccessToken);

        var invalidToken = tokenFactory(login.UserId);

        await AssertAllEndpointsRejectedAsync(
            client,
            invalidToken);

        // Invalid requests must not invalidate the real session.
        await AssertAuthorizedAsync(
            client,
            "/api/profile",
            login.AccessToken);
    }

    private static async Task AssertAllEndpointsRejectedAsync(
        HttpClient client,
        string token)
    {
        foreach (var path in ProtectedPaths)
        {
            using var response = await SendAsync(
                client,
                path,
                token);

            Assert.Equal(
                HttpStatusCode.Unauthorized,
                response.StatusCode);

            Assert.Contains(
                response.Headers.WwwAuthenticate,
                header => string.Equals(
                    header.Scheme,
                    "Bearer",
                    StringComparison.OrdinalIgnoreCase));

            using var json = JsonDocument.Parse(
                await response.Content.ReadAsStringAsync());

            var root = json.RootElement;

            Assert.False(
                root.GetProperty("success").GetBoolean());

            Assert.Equal(
                401,
                root.GetProperty("status").GetInt32());

            Assert.Equal(
                "INVALID_ACCESS_TOKEN",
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
    }

    private static async Task AssertAuthorizedAsync(
        HttpClient client,
        string path,
        string token)
    {
        using var response = await SendAsync(
            client,
            path,
            token);

        Assert.Equal(
            HttpStatusCode.OK,
            response.StatusCode);

        using var json = JsonDocument.Parse(
            await response.Content.ReadAsStringAsync());

        Assert.True(
            json.RootElement
                .GetProperty("success")
                .GetBoolean());

        Assert.Equal(
            200,
            json.RootElement
                .GetProperty("status")
                .GetInt32());

        Assert.Equal(
            JsonValueKind.Object,
            json.RootElement
                .GetProperty("data")
                .ValueKind);
    }

    private static async Task<AuthResponse> SeedLoginAsync(
        PostgresTestDatabase database,
        TestWebApplicationFactory factory)
    {
        await using (var context = database.CreateContext())
        {
            var user = new User
            {
                Username = "profile-security",
                FirstName = "Profile",
                LastName = "Security",
                Email = "profile-security@example.test",
                EmailVerified = true,
                CreatedAtUtc = DateTime.UtcNow
            };

            user.PasswordHash =
                new PasswordHasher<User>()
                    .HashPassword(user, Password);

            context.Users.Add(user);

            await context.SaveChangesAsync();
        }

        return await LoginAsync(factory);
    }

    private static async Task<AuthResponse> LoginAsync(
        TestWebApplicationFactory factory)
    {
        await using var scope =
            factory.Services.CreateAsyncScope();

        var service = scope.ServiceProvider
            .GetRequiredService<IAuthService>();

        return await service.LoginAsync(
            new LoginRequest
            {
                Email = "profile-security@example.test",
                Password = Password
            },
            CancellationToken.None);
    }

    private static async Task<HttpResponseMessage> SendAsync(
        HttpClient client,
        string path,
        string token)
    {
        using var request = new HttpRequestMessage(
            HttpMethod.Get,
            path);

        request.Headers.Authorization =
            new AuthenticationHeaderValue(
                "Bearer",
                token);

        return await client.SendAsync(request);
    }

    private static string CreateToken(
        string? userId,
        string? tokenVersion = "0",
        string? issuer = null,
        string? audience = null,
        string? secret = null,
        DateTime? expiresAtUtc = null,
        DateTime? notBeforeUtc = null,
        bool signed = true)
    {
        var claims = new List<Claim>();

        if (userId is not null)
        {
            claims.Add(new Claim(
                JwtRegisteredClaimNames.Sub,
                userId));

            claims.Add(new Claim(
                ClaimTypes.NameIdentifier,
                userId));
        }

        if (tokenVersion is not null)
        {
            claims.Add(new Claim(
                "token_version",
                tokenVersion));
        }

        SigningCredentials? credentials = null;

        if (signed)
        {
            var key = new SymmetricSecurityKey(
                Encoding.UTF8.GetBytes(
                    secret ??
                    TestWebApplicationFactory.JwtSecret));

            credentials = new SigningCredentials(
                key,
                SecurityAlgorithms.HmacSha256);
        }

        var token = new JwtSecurityToken(
            issuer: issuer ??
                TestWebApplicationFactory.JwtIssuer,

            audience: audience ??
                TestWebApplicationFactory.JwtAudience,

            claims: claims,

            notBefore: notBeforeUtc,

            expires: expiresAtUtc ??
                DateTime.UtcNow.AddMinutes(60),

            signingCredentials: credentials);

        return new JwtSecurityTokenHandler()
            .WriteToken(token);
    }
}
