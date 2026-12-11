using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services.Security;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Net.Http.Headers;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class WebCookieAuthIntegrationTests
{
    private const string Email = "cookie-auth@example.test";
    private const string Password = "a-strong-password";

    private const string WebRoute = "/api/auth/web";
    private const string MobileRoute = "/api/auth";

    private const string CsrfHeader = "X-Checkrix-CSRF";

    private const string CookieName =
        RefreshTokenCookieService.CookieName;

    // --------------------------------------------------
    // WEB LOGIN
    // --------------------------------------------------

    [PostgresFact]
    public async Task Web_login_returns_access_token_without_refresh_token()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedUserAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var response = await LoginAsync(client);

        var data = await ReadSuccessAsync(response);

        Assert.False(string.IsNullOrWhiteSpace(
            data.GetProperty("accessToken").GetString()));

        Assert.False(
            data.TryGetProperty("refreshToken", out _));

        Assert.Equal(
            Email,
            data.GetProperty("email").GetString());

        Assert.True(
            data.GetProperty("emailVerified").GetBoolean());

        Assert.True(
            data.GetProperty("hasPassword").GetBoolean());

        await AssertActiveTokensAsync(database, 1);
    }

    [PostgresFact]
    public async Task Web_login_sets_secure_httponly_cookie()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedUserAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var response = await LoginAsync(client);

        await ReadSuccessAsync(response);

        var cookie = ReadCookie(response);

        Assert.Equal(CookieName, cookie.Name.ToString());
        Assert.True(cookie.HttpOnly);
        Assert.True(cookie.Secure);

        Assert.Equal(
            SameSiteMode.Strict,
            cookie.SameSite);

        Assert.Equal(
            WebRoute,
            cookie.Path.ToString());

        Assert.False(cookie.Domain.HasValue);

        Assert.NotNull(cookie.Expires);

        Assert.True(
            cookie.Expires!.Value > DateTimeOffset.UtcNow);

        Assert.False(string.IsNullOrWhiteSpace(
            cookie.Value.ToString()));
    }

    [PostgresFact]
    public async Task Web_login_cookie_expiry_matches_response()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedUserAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var response = await LoginAsync(client);

        var data = await ReadSuccessAsync(response);

        var expected = data
            .GetProperty("refreshTokenExpiresAtUtc")
            .GetDateTimeOffset();

        var cookie = ReadCookie(response);

        Assert.NotNull(cookie.Expires);

        var difference = Math.Abs(
            (cookie.Expires!.Value - expected).TotalSeconds);

        Assert.InRange(difference, 0, 1);
    }

    [PostgresFact]
    public async Task Web_login_response_cannot_be_cached()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedUserAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var response = await LoginAsync(client);

        await ReadSuccessAsync(response);

        Assert.NotNull(response.Headers.CacheControl);

        Assert.True(
            response.Headers.CacheControl!.NoStore);
    }

    [PostgresFact]
    public async Task Invalid_password_does_not_issue_cookie()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedUserAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var response = await LoginAsync(
            client,
            "incorrect-password");

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);

        Assert.False(
            response.Headers.Contains("Set-Cookie"));

        await AssertActiveTokensAsync(database, 0);
    }

    // --------------------------------------------------
    // CSRF PROTECTION
    // --------------------------------------------------

    [PostgresFact]
    public Task Missing_csrf_header_is_rejected_login() =>
        Missing_csrf_header_is_rejected("login");

    [PostgresFact]
    public Task Missing_csrf_header_is_rejected_google() =>
        Missing_csrf_header_is_rejected("google");

    [PostgresFact]
    public Task Missing_csrf_header_is_rejected_refresh() =>
        Missing_csrf_header_is_rejected("refresh");

    [PostgresFact]
    public Task Missing_csrf_header_is_rejected_logout() =>
        Missing_csrf_header_is_rejected("logout");

    private async Task Missing_csrf_header_is_rejected(string endpoint)
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedUserAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var response = await SendAsync(
            client,
            endpoint,
            body: CreateBody(endpoint),
            csrf: null);

        Assert.Equal(
            HttpStatusCode.Forbidden,
            response.StatusCode);

        Assert.False(
            response.Headers.Contains("Set-Cookie"));

        await AssertActiveTokensAsync(database, 0);
    }

    [PostgresFact]
    public Task Invalid_csrf_header_is_rejected_0() =>
        Invalid_csrf_header_is_rejected("0");

    [PostgresFact]
    public Task Invalid_csrf_header_is_rejected_invalid() =>
        Invalid_csrf_header_is_rejected("invalid");

    private async Task Invalid_csrf_header_is_rejected(string csrf)
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedUserAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var response = await SendAsync(
            client,
            "login",
            body: new { Email, Password },
            csrf: csrf);

        Assert.Equal(
            HttpStatusCode.Forbidden,
            response.StatusCode);

        Assert.False(
            response.Headers.Contains("Set-Cookie"));

        await AssertActiveTokensAsync(database, 0);
    }

    // --------------------------------------------------
    // REFRESH
    // --------------------------------------------------

    [PostgresFact]
    public async Task Refresh_without_cookie_is_unauthorized()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var response = await SendAsync(
            client,
            "refresh");

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }

    [PostgresFact]
    public async Task Invalid_cookie_is_unauthorized()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var response = await SendAsync(
            client,
            "refresh",
            cookie: new string('x', 64));

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);

        AssertClearedCookie(response);

        await AssertActiveTokensAsync(database, 0);
    }

    [PostgresFact]
    public async Task Refresh_rotates_cookie_and_preserves_user()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedUserAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var login = await LoginAsync(client);

        var loginData = await ReadSuccessAsync(login);
        var oldCookie = ReadCookie(login).Value.ToString();

        using var refresh = await SendAsync(
            client,
            "refresh",
            cookie: oldCookie);

        var refreshData = await ReadSuccessAsync(refresh);

        var newCookie =
            ReadCookie(refresh).Value.ToString();

        Assert.NotEqual(oldCookie, newCookie);

        Assert.Equal(
            loginData.GetProperty("userId").GetInt32(),
            refreshData.GetProperty("userId").GetInt32());

        Assert.False(
            refreshData.TryGetProperty("refreshToken", out _));

        Assert.False(string.IsNullOrWhiteSpace(
            refreshData.GetProperty("accessToken").GetString()));

        await using var context = database.CreateContext();

        var tokens = await context.RefreshTokens
            .AsNoTracking()
            .ToListAsync();

        Assert.Equal(2, tokens.Count);

        Assert.Single(
            tokens.Select(x => x.FamilyId).Distinct());

        Assert.Single(
            tokens,
            x => x.RevokedAtUtc == null);

        Assert.Single(
            tokens,
            x => x.RevokedAtUtc != null);
    }

    [PostgresFact]
    public async Task Replayed_cookie_revokes_token_family()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedUserAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var login = await LoginAsync(client);

        await ReadSuccessAsync(login);

        var oldCookie = ReadCookie(login).Value.ToString();

        using var refresh = await SendAsync(
            client,
            "refresh",
            cookie: oldCookie);

        await ReadSuccessAsync(refresh);

        var newCookie = ReadCookie(refresh).Value.ToString();

        using var replay = await SendAsync(
            client,
            "refresh",
            cookie: oldCookie);

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            replay.StatusCode);

        AssertClearedCookie(replay);

        await AssertActiveTokensAsync(database, 0);

        using var rejected = await SendAsync(
            client,
            "refresh",
            cookie: newCookie);

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            rejected.StatusCode);
    }

    // --------------------------------------------------
    // LOGOUT
    // --------------------------------------------------

    [PostgresFact]
    public async Task Logout_clears_cookie_and_revokes_session()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedUserAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var login = await LoginAsync(client);

        await ReadSuccessAsync(login);

        var token = ReadCookie(login).Value.ToString();

        using var logout = await SendAsync(
            client,
            "logout",
            cookie: token);

        await ReadSuccessAsync(logout);

        var deleted = ReadCookie(logout);

        Assert.Equal(CookieName, deleted.Name.ToString());
        Assert.Equal(WebRoute, deleted.Path.ToString());

        Assert.True(deleted.HttpOnly);
        Assert.True(deleted.Secure);

        Assert.Equal(
            SameSiteMode.Strict,
            deleted.SameSite);

        Assert.NotNull(deleted.Expires);

        Assert.True(
            deleted.Expires!.Value <= DateTimeOffset.UtcNow);

        await AssertActiveTokensAsync(database, 0);

        using var refresh = await SendAsync(
            client,
            "refresh",
            cookie: token);

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            refresh.StatusCode);
    }

    [PostgresFact]
    public async Task Logout_without_cookie_is_idempotent()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var first = await SendAsync(
            client,
            "logout");

        await ReadSuccessAsync(first);

        using var second = await SendAsync(
            client,
            "logout");

        await ReadSuccessAsync(second);

        Assert.Equal(
            CookieName,
            ReadCookie(second).Name.ToString());
    }

    [PostgresFact]
    public async Task Logout_without_csrf_does_not_revoke_session()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedUserAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var login = await LoginAsync(client);

        await ReadSuccessAsync(login);

        var token = ReadCookie(login).Value.ToString();

        using var logout = await SendAsync(
            client,
            "logout",
            cookie: token,
            csrf: null);

        Assert.Equal(
            HttpStatusCode.Forbidden,
            logout.StatusCode);

        Assert.False(
            logout.Headers.Contains("Set-Cookie"));

        await AssertActiveTokensAsync(database, 1);
    }

    // --------------------------------------------------
    // MOBILE BACKWARD COMPATIBILITY
    // --------------------------------------------------

    [PostgresFact]
    public async Task Mobile_login_still_returns_refresh_token()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedUserAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var response = await client.PostAsJsonAsync(
            MobileRoute + "/login",
            new { Email, Password });

        var data = await ReadSuccessAsync(response);

        Assert.False(string.IsNullOrWhiteSpace(
            data.GetProperty("accessToken").GetString()));

        Assert.False(string.IsNullOrWhiteSpace(
            data.GetProperty("refreshToken").GetString()));

        Assert.False(
            response.Headers.Contains("Set-Cookie"));
    }

    [PostgresFact]
    public async Task Mobile_refresh_and_logout_remain_compatible()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedUserAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var login = await client.PostAsJsonAsync(
            MobileRoute + "/login",
            new { Email, Password });

        var loginData = await ReadSuccessAsync(login);

        var oldToken = loginData
            .GetProperty("refreshToken")
            .GetString();

        using var refresh = await client.PostAsJsonAsync(
            MobileRoute + "/refresh",
            new { RefreshToken = oldToken });

        var refreshData = await ReadSuccessAsync(refresh);

        var newToken = refreshData
            .GetProperty("refreshToken")
            .GetString();

        Assert.False(string.IsNullOrWhiteSpace(newToken));

        Assert.NotEqual(oldToken, newToken);

        Assert.False(
            refresh.Headers.Contains("Set-Cookie"));

        using var logout = await client.PostAsJsonAsync(
            MobileRoute + "/logout",
            new { RefreshToken = newToken });

        Assert.True(logout.IsSuccessStatusCode);

        await AssertActiveTokensAsync(database, 0);
    }

    // --------------------------------------------------
    // HELPERS
    // --------------------------------------------------

    [PostgresFact]
    public async Task Expired_refresh_cookie_is_cleared()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedUserAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var login = await LoginAsync(client);

        await ReadSuccessAsync(login);

        var cookie = ReadCookie(login).Value.ToString();

        await using (var context = database.CreateContext())
        {
            var expiredAt = DateTime.UtcNow.AddMinutes(-1);

            await context.RefreshTokens.ExecuteUpdateAsync(
                setters => setters.SetProperty(
                    x => x.ExpiresAtUtc,
                    expiredAt));
        }

        using var response = await SendAsync(
            client,
            "refresh",
            cookie: cookie);

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);

        AssertClearedCookie(response);
    }

    [PostgresFact]
    public async Task Revoked_refresh_cookie_is_cleared()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedUserAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var login = await LoginAsync(client);

        await ReadSuccessAsync(login);

        var cookie = ReadCookie(login).Value.ToString();

        await using (var context = database.CreateContext())
        {
            var revokedAt = DateTime.UtcNow;

            await context.RefreshTokens.ExecuteUpdateAsync(
                setters => setters.SetProperty(
                    x => x.RevokedAtUtc,
                    revokedAt));
        }

        using var response = await SendAsync(
            client,
            "refresh",
            cookie: cookie);

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);

        AssertClearedCookie(response);

        await AssertActiveTokensAsync(database, 0);
    }

    [PostgresFact]
    public async Task Refresh_without_csrf_does_not_clear_cookie()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedUserAsync(database);

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = CreateClient(factory);

        using var login = await LoginAsync(client);

        await ReadSuccessAsync(login);

        var cookie = ReadCookie(login).Value.ToString();

        using var response = await SendAsync(
            client,
            "refresh",
            cookie: cookie,
            csrf: null);

        Assert.Equal(
            HttpStatusCode.Forbidden,
            response.StatusCode);

        Assert.False(
            response.Headers.Contains("Set-Cookie"));

        await AssertActiveTokensAsync(database, 1);
    }

    private static void AssertClearedCookie(
        HttpResponseMessage response)
    {
        var cookie = ReadCookie(response);

        Assert.Equal(
            CookieName,
            cookie.Name.ToString());

        Assert.Equal(
            WebRoute,
            cookie.Path.ToString());

        Assert.True(cookie.HttpOnly);
        Assert.True(cookie.Secure);

        Assert.Equal(
            SameSiteMode.Strict,
            cookie.SameSite);

        Assert.False(cookie.Domain.HasValue);

        Assert.True(
            (cookie.Expires.HasValue &&
             cookie.Expires.Value <= DateTimeOffset.UtcNow) ||
            (cookie.MaxAge.HasValue &&
             cookie.MaxAge.Value <= TimeSpan.Zero));
    }

    private static HttpClient CreateClient(
        TestWebApplicationFactory factory)
    {
        return factory.CreateClient(
            new WebApplicationFactoryClientOptions
            {
                BaseAddress = new Uri("https://localhost"),
                AllowAutoRedirect = false,
                HandleCookies = false
            });
    }

    private static async Task SeedUserAsync(
        PostgresTestDatabase database)
    {
        await using var context = database.CreateContext();

        var user = new User
        {
            Username = "cookie-auth-player",
            FirstName = "Cookie",
            LastName = "Auth",
            Email = Email,
            EmailVerified = true,
            CreatedAtUtc = DateTime.UtcNow
        };

        user.PasswordHash =
            new PasswordHasher<User>()
                .HashPassword(user, Password);

        context.Users.Add(user);

        await context.SaveChangesAsync();
    }

    private static Task<HttpResponseMessage> LoginAsync(
        HttpClient client,
        string password = Password)
    {
        return SendAsync(
            client,
            "login",
            body: new
            {
                Email,
                Password = password
            });
    }

    private static object? CreateBody(string endpoint)
    {
        return endpoint switch
        {
            "login" => new { Email, Password },
            "google" => new
            {
                IdToken = new string('a', 1024)
            },
            _ => null
        };
    }

    private static async Task<HttpResponseMessage> SendAsync(
        HttpClient client,
        string endpoint,
        object? body = null,
        string? cookie = null,
        string? csrf = "1")
    {
        using var request = new HttpRequestMessage(
            HttpMethod.Post,
            WebRoute + "/" + endpoint);

        if (body != null)
        {
            request.Content = JsonContent.Create(body);
        }

        if (csrf != null)
        {
            request.Headers.Add(CsrfHeader, csrf);
        }

        if (cookie != null)
        {
            request.Headers.TryAddWithoutValidation(
                "Cookie",
                CookieName + "=" + cookie);
        }

        return await client.SendAsync(request);
    }

    private static SetCookieHeaderValue ReadCookie(
        HttpResponseMessage response)
    {
        Assert.True(
            response.Headers.TryGetValues(
                "Set-Cookie",
                out var headers));

        var cookies = headers!
            .Select(value => SetCookieHeaderValue.Parse(value))
            .ToList();

        return Assert.Single(
            cookies,
            x => x.Name.ToString() == CookieName);
    }

    private static async Task<JsonElement> ReadSuccessAsync(
        HttpResponseMessage response)
    {
        Assert.Equal(
            HttpStatusCode.OK,
            response.StatusCode);

        using var document = JsonDocument.Parse(
            await response.Content.ReadAsStringAsync());

        Assert.True(
            document.RootElement
                .GetProperty("success")
                .GetBoolean());

        return document.RootElement
            .GetProperty("data")
            .Clone();
    }

    private static async Task AssertActiveTokensAsync(
        PostgresTestDatabase database,
        int expected)
    {
        await using var context = database.CreateContext();

        Assert.Equal(
            expected,
            await context.RefreshTokens.CountAsync(
                x => x.RevokedAtUtc == null));
    }
}
