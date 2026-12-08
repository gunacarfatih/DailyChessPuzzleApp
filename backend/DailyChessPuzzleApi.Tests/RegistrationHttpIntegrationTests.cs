using System.Net;
using System.Net.Http.Json;
using System.Text.Json;

using DailyChessPuzzleApi.DTOs.Auth;

using Microsoft.EntityFrameworkCore;

using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class RegistrationHttpIntegrationTests
{
    private const string Password =
        "a-strong-password";

    // --------------------------------------------------
    // NORMAL REGISTRATION
    // --------------------------------------------------

    [PostgresFact]
    public async Task Valid_registration_requires_email_verification()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var response = await RegisterAsync(
            factory, client,
            "ChessPlayer",
            "player@example.test");

        await AssertSuccessAsync(response);

        await using var context =
            database.CreateContext();

        var user = await context.Users.SingleAsync();

        Assert.Equal("ChessPlayer", user.Username);

        Assert.Equal(
            "chessplayer",
            user.NormalizedUsername);

        Assert.Equal(
            "player@example.test",
            user.Email);

        Assert.True(user.EmailVerified);

        Assert.NotNull(user.PasswordHash);

        Assert.Null(
            user.EmailVerificationCodeHash);

        Assert.Null(
            user.EmailVerificationCodeExpiresAtUtc);

        Assert.Equal(0, user.TokenVersion);

        Assert.Empty(
            await context.RefreshTokens.ToListAsync());
    }

    // --------------------------------------------------
    // SEQUENTIAL REGISTRATION CONFLICTS
    // --------------------------------------------------

    [PostgresFact]
    public async Task Duplicate_email_returns_conflict()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var first = await RegisterAsync(
            factory, client,
            "first-player",
            "same@example.test");

        await AssertSuccessAsync(first);

        using var second = await RegisterAsync(
            factory, client,
            "second-player",
            "same@example.test");

        await AssertFailureAsync(
            second,
            HttpStatusCode.Conflict,
            "EMAIL_ALREADY_EXISTS");

        await using var context =
            database.CreateContext();

        Assert.Equal(
            1,
            await context.Users.CountAsync());
    }

    [PostgresFact]
    public async Task Duplicate_username_returns_conflict()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var first = await RegisterAsync(
            factory, client,
            "same-player",
            "first@example.test");

        await AssertSuccessAsync(first);

        using var second = await RegisterAsync(
            factory, client,
            "same-player",
            "second@example.test");

        await AssertFailureAsync(
            second,
            HttpStatusCode.Conflict,
            "USERNAME_ALREADY_EXISTS");

        await using var context =
            database.CreateContext();

        Assert.Equal(
            1,
            await context.Users.CountAsync());
    }

    [PostgresFact]
    public async Task Username_with_different_casing_returns_conflict()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var first = await RegisterAsync(
            factory, client,
            "ChessPlayer",
            "first@example.test");

        await AssertSuccessAsync(first);

        using var second = await RegisterAsync(
            factory, client,
            "chessplayer",
            "second@example.test");

        await AssertFailureAsync(
            second,
            HttpStatusCode.Conflict,
            "USERNAME_ALREADY_EXISTS");

        await using var context =
            database.CreateContext();

        var user = await context.Users.SingleAsync();

        Assert.Equal("ChessPlayer", user.Username);

        Assert.Equal(
            "chessplayer",
            user.NormalizedUsername);
    }

    // --------------------------------------------------
    // CONCURRENT REGISTRATION CONFLICTS
    // --------------------------------------------------

    [PostgresFact]
    public async Task Concurrent_registration_with_same_email_allows_only_one_account()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        const string email = "same@example.test";

        var responses = await Task.WhenAll(
            RegisterAsync(
                factory,
                client,
                "first-player",
                email),
            RegisterAsync(
                factory,
                client,
                "second-player",
                email));

        using var first = responses[0];
        using var second = responses[1];

        var successful = Assert.Single(
            responses,
            response =>
                response.StatusCode == HttpStatusCode.Accepted);

        var rejected = Assert.Single(
            responses,
            response =>
                response.StatusCode != HttpStatusCode.Accepted);

        await AssertSuccessAsync(successful);

        if (rejected.StatusCode == HttpStatusCode.Conflict)
        {
            await AssertFailureAsync(
                rejected,
                HttpStatusCode.Conflict,
                "EMAIL_ALREADY_EXISTS");
        }
        else
        {
            await AssertFailureAsync(
                rejected,
                HttpStatusCode.TooManyRequests,
                "REGISTRATION_EMAIL_RATE_LIMIT_EXCEEDED");
        }

        await using var context = database.CreateContext();

        var user = await context.Users.SingleAsync();

        Assert.Equal(email, user.Email);
        Assert.True(user.EmailVerified);
        Assert.NotNull(user.PasswordHash);

        Assert.Equal(
            ReferenceEquals(successful, first)
                ? "first-player"
                : "second-player",
            user.Username);

        Assert.Empty(
            await context.RefreshTokens.ToListAsync());
    }

    [PostgresFact]
    public async Task Concurrent_registration_with_same_username_returns_accepted_and_conflict()
    {
        await AssertConcurrentConflictAsync(
            firstUsername: "same-player",
            firstEmail: "first@example.test",
            secondUsername: "same-player",
            secondEmail: "second@example.test",
            expectedErrorCode: "USERNAME_ALREADY_EXISTS");
    }

    [PostgresFact]
    public async Task Concurrent_registration_with_different_username_casing_returns_accepted_and_conflict()
    {
        await AssertConcurrentConflictAsync(
            firstUsername: "ChessPlayer",
            firstEmail: "first@example.test",
            secondUsername: "chessplayer",
            secondEmail: "second@example.test",
            expectedErrorCode: "USERNAME_ALREADY_EXISTS");
    }

    [PostgresFact]
    public async Task Concurrent_registration_of_distinct_users_returns_two_accepted_responses()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var gate = new UserWriteRaceInterceptor();

        using var factory =
            new TestWebApplicationFactory(
                database,
                gate);

        using var client = factory.CreateClient();

        var responses = await Task.WhenAll(
            RegisterAsync(
                factory, client,
                "first-player",
                "first@example.test"),

            RegisterAsync(
                factory, client,
                "second-player",
                "second@example.test"));

        using var first = responses[0];
        using var second = responses[1];

        Assert.Equal(2, gate.ArrivedCount);

        await AssertSuccessAsync(first);
        await AssertSuccessAsync(second);

        await using var context =
            database.CreateContext();

        var users = await context.Users
            .OrderBy(user => user.Username)
            .ToListAsync();

        Assert.Equal(2, users.Count);

        Assert.Equal(
            "first-player",
            users[0].Username);

        Assert.Equal(
            "first@example.test",
            users[0].Email);

        Assert.Equal(
            "second-player",
            users[1].Username);

        Assert.Equal(
            "second@example.test",
            users[1].Email);

        Assert.All(
            users,
            user => Assert.True(user.EmailVerified));

        Assert.Empty(
            await context.RefreshTokens.ToListAsync());
    }

    // --------------------------------------------------
    // USERNAME VALIDATION
    // --------------------------------------------------

    [PostgresFact]
    public async Task Username_shorter_than_minimum_after_trim_returns_bad_request()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var response = await RegisterAsync(
            factory, client,
            "  ab  ",
            "player@example.test");

        await AssertFailureAsync(
            response,
            HttpStatusCode.BadRequest,
            "INVALID_USERNAME");

        await using var context =
            database.CreateContext();

        Assert.Equal(
            0,
            await context.Users.CountAsync());
    }

    [PostgresFact]
    public async Task Username_duplicate_after_trim_returns_conflict()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var first = await RegisterAsync(
            factory, client,
            "  ChessPlayer  ",
            "first@example.test");

        await AssertSuccessAsync(first);

        using var second = await RegisterAsync(
            factory, client,
            " chessplayer ",
            "second@example.test");

        await AssertFailureAsync(
            second,
            HttpStatusCode.Conflict,
            "USERNAME_ALREADY_EXISTS");

        await using var context =
            database.CreateContext();

        var user = await context.Users.SingleAsync();

        Assert.Equal(
            "ChessPlayer",
            user.Username);

        Assert.Equal(
            "chessplayer",
            user.NormalizedUsername);
    }

    // --------------------------------------------------
    // HELPERS
    // --------------------------------------------------

    [PostgresFact]
    public async Task Registration_without_otp_creates_no_user_or_token()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        const string email = "pending@example.test";

        using var response = await client.PostAsJsonAsync(
            "/api/auth/register",
            new RegisterRequest
            {
                Username = "pending-player",
                FirstName = "Registration",
                LastName = "Test",
                Email = email,
                Password = Password
            });

        await AssertSuccessAsync(response);

        using var document = JsonDocument.Parse(
            await response.Content.ReadAsStringAsync());

        var data = document.RootElement.GetProperty("data");

        Assert.True(
            data.GetProperty("emailVerificationRequired")
                .GetBoolean());

        Assert.False(data.TryGetProperty("accessToken", out _));
        Assert.False(data.TryGetProperty("refreshToken", out _));

        var ticket = data.GetProperty("verificationTicket")
            .GetString();

        Assert.False(string.IsNullOrWhiteSpace(ticket));

        await using var context = database.CreateContext();

        Assert.Empty(await context.Users.ToListAsync());
        Assert.Empty(await context.RefreshTokens.ToListAsync());

        var pending = await context.PendingRegistrations
            .SingleAsync();

        Assert.Equal(email, pending.Email);
        Assert.NotEqual(ticket, pending.TicketHash);

        var code = factory.GetVerificationCode(email);

        using var wrong = await client.PostAsJsonAsync(
            "/api/auth/registration/verify",
            new RegistrationVerificationRequest
            {
                VerificationTicket = ticket!,
                Code = code == "000000" ? "000001" : "000000"
            });

        Assert.False(wrong.IsSuccessStatusCode);

        Assert.Empty(await context.Users.ToListAsync());

        using var verified = await client.PostAsJsonAsync(
            "/api/auth/registration/verify",
            new RegistrationVerificationRequest
            {
                VerificationTicket = ticket!,
                Code = code
            });

        Assert.Equal(HttpStatusCode.OK, verified.StatusCode);

        context.ChangeTracker.Clear();

        Assert.True(
            (await context.Users.SingleAsync()).EmailVerified);

        Assert.Empty(await context.PendingRegistrations.ToListAsync());
        Assert.Empty(await context.RefreshTokens.ToListAsync());

        using var replay = await client.PostAsJsonAsync(
            "/api/auth/registration/verify",
            new RegistrationVerificationRequest
            {
                VerificationTicket = ticket!,
                Code = code
            });

        Assert.False(replay.IsSuccessStatusCode);
    }


    private static async Task<HttpResponseMessage> RegisterAsync(
        TestWebApplicationFactory factory,
        HttpClient client,
        string username,
        string email)
    {
        var response = await client.PostAsJsonAsync(
            "/api/auth/register",
            new RegisterRequest
            {
                Username = username,
                FirstName = "Registration",
                LastName = "Test",
                Email = email,
                Password = Password,
                CountryCode = "TR"
            });

        if (response.StatusCode != HttpStatusCode.Accepted)
        {
            return response;
        }

        using var document = JsonDocument.Parse(
            await response.Content.ReadAsStringAsync());

        var data = document.RootElement.GetProperty("data");

        Assert.True(
            data.GetProperty("emailVerificationRequired")
                .GetBoolean());

        var ticket = data.GetProperty("verificationTicket")
            .GetString();

        Assert.False(string.IsNullOrWhiteSpace(ticket));

        var verification = await client.PostAsJsonAsync(
            "/api/auth/registration/verify",
            new RegistrationVerificationRequest
            {
                VerificationTicket = ticket!,
                Code = factory.GetVerificationCode(email)
            });

        if (!verification.IsSuccessStatusCode)
        {
            response.Dispose();
            return verification;
        }

        verification.Dispose();

        return response;
    }

    private static async Task AssertSuccessAsync(
        HttpResponseMessage response)
    {
        var content =
            await response.Content.ReadAsStringAsync();

        Assert.True(
            response.StatusCode == HttpStatusCode.Accepted,
            $"Expected HTTP 202, received " +
            $"{(int)response.StatusCode}. Body: {content}");

        using var document =
            JsonDocument.Parse(content);

        var root = document.RootElement;

        Assert.True(
            root.GetProperty("success").GetBoolean());
    }

    private static async Task AssertFailureAsync(
        HttpResponseMessage response,
        HttpStatusCode expectedStatus,
        string expectedErrorCode)
    {
        var content =
            await response.Content.ReadAsStringAsync();

        Assert.True(
            response.StatusCode == expectedStatus,
            $"Expected HTTP {(int)expectedStatus}, " +
            $"received {(int)response.StatusCode}. " +
            $"Body: {content}");

        using var document =
            JsonDocument.Parse(content);

        var root = document.RootElement;

        Assert.False(
            root.GetProperty("success").GetBoolean());

        Assert.Equal(
            (int)expectedStatus,
            root.GetProperty("status").GetInt32());

        Assert.Equal(
            expectedErrorCode,
            root.GetProperty("errorCode").GetString());
    }

    private static async Task AssertConcurrentConflictAsync(
        string firstUsername,
        string firstEmail,
        string secondUsername,
        string secondEmail,
        string expectedErrorCode)
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var gate = new UserWriteRaceInterceptor();

        using var factory =
            new TestWebApplicationFactory(
                database,
                gate);

        using var client = factory.CreateClient();

        var responses = await Task.WhenAll(
            RegisterAsync(
                factory, client,
                firstUsername,
                firstEmail),

            RegisterAsync(
                factory, client,
                secondUsername,
                secondEmail));

        using var first = responses[0];
        using var second = responses[1];

        Assert.Equal(2, gate.ArrivedCount);

        var successfulResponse = Assert.Single(
            responses, response =>
                response.StatusCode ==
                HttpStatusCode.Accepted);

        var conflictResponse = Assert.Single(
            responses, response =>
                response.StatusCode ==
                HttpStatusCode.Conflict);

        await AssertSuccessAsync(
            successfulResponse);

        await AssertFailureAsync(
            conflictResponse,
            HttpStatusCode.Conflict,
            expectedErrorCode);

        await using var context =
            database.CreateContext();

        var user = await context.Users.SingleAsync();

        if (ReferenceEquals(
                successfulResponse,
                first))
        {
            Assert.Equal(
                firstUsername,
                user.Username);

            Assert.Equal(
                firstEmail,
                user.Email);
        }
        else
        {
            Assert.Equal(
                secondUsername,
                user.Username);

            Assert.Equal(
                secondEmail,
                user.Email);
        }

        Assert.True(user.EmailVerified);

        Assert.NotNull(user.PasswordHash);

        Assert.Empty(
            await context.RefreshTokens.ToListAsync());
    }
}