using System.Data.Common;
using System.IdentityModel.Tokens.Jwt;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Security.Claims;
using System.Text;

using DailyChessPuzzleApi.DTOs.Auth;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Services;

using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.IdentityModel.Tokens;

using Xunit;
using Xunit.Abstractions;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class TokenVersionHttpIntegrationTests(ITestOutputHelper output)
{
    private const string Email =
        "http-auth@example.test";

    private const string Password =
        "a-strong-password";

    private const string NewPassword =
        "another-strong-password";

    [PostgresFact]
    public async Task Valid_access_token_can_access_protected_endpoint()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var login = await SeedLoginAsync(
            database, factory);

        using var response = await SendChangePasswordAsync(
            client,
            login.AccessToken,
            Password,
            NewPassword);

        Assert.Equal(
            HttpStatusCode.OK,
            response.StatusCode);
    }

    [PostgresFact]
    public async Task Old_access_token_is_rejected_after_password_change()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var login = await SeedLoginAsync(
            database, factory);

        using var otherInstance = new TestWebApplicationFactory(database);
        using var otherClient = otherInstance.CreateClient();
        otherClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", login.AccessToken);
        using var warmed = await otherClient.GetAsync("/api/profile");
        Assert.Equal(HttpStatusCode.OK, warmed.StatusCode);

        using var changed = await SendChangePasswordAsync(
            client,
            login.AccessToken,
            Password,
            NewPassword);

        Assert.Equal(
            HttpStatusCode.OK,
            changed.StatusCode);

        using var secondInstanceRejected = await otherClient.GetAsync("/api/profile");
        Assert.Equal(HttpStatusCode.Unauthorized, secondInstanceRejected.StatusCode);

        using var rejected = await SendChangePasswordAsync(
            client,
            login.AccessToken,
            NewPassword,
            Password);

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            rejected.StatusCode);
    }

    [PostgresFact]
    public async Task New_access_token_is_accepted_after_password_change()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var oldLogin = await SeedLoginAsync(
            database, factory);

        using var changed = await SendChangePasswordAsync(
            client,
            oldLogin.AccessToken,
            Password,
            NewPassword);

        Assert.Equal(
            HttpStatusCode.OK,
            changed.StatusCode);

        var newLogin = await LoginAsync(
            factory, NewPassword);

        using var accepted = await SendChangePasswordAsync(
            client,
            newLogin.AccessToken,
            NewPassword,
            Password);

        Assert.Equal(
            HttpStatusCode.OK,
            accepted.StatusCode);
    }

    [PostgresFact]
    public async Task Refresh_token_reuse_invalidates_previous_access_tokens()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var login = await SeedLoginAsync(
            database, factory);

        using var otherInstance = new TestWebApplicationFactory(database);
        using var otherClient = otherInstance.CreateClient();
        otherClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", login.AccessToken);
        using var warmed = await otherClient.GetAsync("/api/profile");
        Assert.Equal(HttpStatusCode.OK, warmed.StatusCode);

        using var rotated = await client.PostAsJsonAsync(
            "/api/auth/refresh",
            new
            {
                refreshToken = login.RefreshToken
            });

        Assert.Equal(
            HttpStatusCode.OK,
            rotated.StatusCode);

        using var replay = await client.PostAsJsonAsync(
            "/api/auth/refresh",
            new
            {
                refreshToken = login.RefreshToken
            });

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            replay.StatusCode);

        using var secondInstanceRejected = await otherClient.GetAsync("/api/profile");
        Assert.Equal(HttpStatusCode.Unauthorized, secondInstanceRejected.StatusCode);

        using var rejected = await SendChangePasswordAsync(
            client,
            login.AccessToken,
            Password,
            NewPassword);

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            rejected.StatusCode);
    }

    [PostgresFact]
    public async Task Access_token_for_nonexistent_user_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        var token = CreateAccessToken(
            int.MaxValue,
            tokenVersion: 0);

        using var response = await SendChangePasswordAsync(
            client,
            token,
            Password,
            NewPassword);

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }

    [PostgresFact]
    public async Task Current_token_burst_reuses_postgres_version()
    {
        await using var database = await PostgresTestDatabase.CreateMigratedAsync();
        using var factory = new TestWebApplicationFactory(database);
        var login = await SeedLoginAsync(database, factory);
        var counter = new TokenVersionReadCounter();
        await using var context = database.CreateContext(counter);
        using var validator = new TokenVersionValidator(TimeProvider.System);

        // Warm the EF query without admitting a cache value.
        Assert.False(await validator.IsCurrentAsync(context, login.UserId, 1, CancellationToken.None));
        counter.Reset();

        for (var i = 0; i < 10; i++)
            Assert.True(await validator.IsCurrentAsync(context, login.UserId, 0, CancellationToken.None));

        output.WriteLine("10 validations used {0} PostgreSQL version reads.", counter.Count);
        Assert.InRange(counter.Count, 1, 9);
    }

    [PostgresFact]
    public async Task Missing_migration_reads_authoritative_version_on_every_request()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        using var factory = new TestWebApplicationFactory(database);
        var login = await SeedLoginAsync(database, factory);
        var counter = new TokenVersionReadCounter();
        await using var context = database.CreateContext(counter);
        using var validator = new TokenVersionValidator(TimeProvider.System);

        Assert.True(await validator.IsCurrentAsync(context, login.UserId, 0, CancellationToken.None));
        Assert.True(await validator.IsCurrentAsync(context, login.UserId, 0, CancellationToken.None));
        Assert.Equal(2, counter.Count);

        await context.Users.Where(u => u.Id == login.UserId)
            .ExecuteUpdateAsync(set => set.SetProperty(u => u.TokenVersion, 1));
        Assert.False(await validator.IsCurrentAsync(context, login.UserId, 0, CancellationToken.None));
    }

    [PostgresFact]
    public async Task Migration_rollback_drains_cached_versions_before_removing_fence()
    {
        await using var database = await PostgresTestDatabase.CreateMigratedAsync();
        using var factory = new TestWebApplicationFactory(database);
        var login = await SeedLoginAsync(database, factory);
        var counter = new TokenVersionReadCounter();
        await using var context = database.CreateContext(counter);
        using var validator = new TokenVersionValidator(TimeProvider.System);

        Assert.False(await validator.IsCurrentAsync(context, login.UserId, 1, CancellationToken.None));
        Assert.True(await validator.IsCurrentAsync(context, login.UserId, 0, CancellationToken.None));
        await database.MigrateAsync("20261130103644_OptimizeProfileHistoryIndex");
        await context.Users.Where(u => u.Id == login.UserId)
            .ExecuteUpdateAsync(set => set.SetProperty(u => u.TokenVersion, 1));

        counter.Reset();
        Assert.False(await validator.IsCurrentAsync(context, login.UserId, 0, CancellationToken.None));
        Assert.True(await validator.IsCurrentAsync(context, login.UserId, 1, CancellationToken.None));
        Assert.True(await validator.IsCurrentAsync(context, login.UserId, 1, CancellationToken.None));
        Assert.Equal(3, counter.Count);
    }

    [PostgresFact]
    public async Task Concurrent_cold_read_observes_committed_revocation()
    {
        await using var database = await PostgresTestDatabase.CreateMigratedAsync();
        using var factory = new TestWebApplicationFactory(database);
        var login = await SeedLoginAsync(database, factory);
        using var warmValidator = new TokenVersionValidator(TimeProvider.System);
        using var coldValidator = new TokenVersionValidator(TimeProvider.System);
        await using var warmContext = database.CreateContext();
        Assert.True(await warmValidator.IsCurrentAsync(warmContext, login.UserId, 0, CancellationToken.None));

        await using var writer = database.CreateContext();
        await using var transaction = await writer.Database.BeginTransactionAsync();
        await writer.Users.Where(u => u.Id == login.UserId)
            .ExecuteUpdateAsync(set => set.SetProperty(u => u.TokenVersion, 1));

        var counter = new TokenVersionReadCounter();
        await using var coldContext = database.CreateContext(counter);
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(10));
        var waitingRead = coldValidator.IsCurrentAsync(coldContext, login.UserId, 0, timeout.Token);
        await counter.ReadStarted.Task.WaitAsync(timeout.Token);
        Assert.False(waitingRead.IsCompleted);
        await transaction.CommitAsync(timeout.Token);

        Assert.False(await waitingRead);
        Assert.False(await warmValidator.IsCurrentAsync(warmContext, login.UserId, 0, timeout.Token));
        Assert.True(await coldValidator.IsCurrentAsync(coldContext, login.UserId, 1, timeout.Token));
    }

    [PostgresFact]
    public async Task Deleted_account_cannot_use_token_on_other_instance()
    {
        await using var database = await PostgresTestDatabase.CreateMigratedAsync();
        using var primary = new TestWebApplicationFactory(database);
        using var otherInstance = new TestWebApplicationFactory(database);
        var login = await SeedLoginAsync(database, primary);
        using var client = primary.CreateClient();
        using var otherClient = otherInstance.CreateClient();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", login.AccessToken);
        otherClient.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", login.AccessToken);

        using var warm = await otherClient.GetAsync("/api/profile");
        Assert.Equal(HttpStatusCode.OK, warm.StatusCode);
        using var request = new HttpRequestMessage(HttpMethod.Delete, "/api/auth/account")
        {
            Content = JsonContent.Create(new { currentPassword = Password })
        };
        using var deletion = await client.SendAsync(request);
        Assert.Equal(HttpStatusCode.OK, deletion.StatusCode);
        using var rejected = await otherClient.GetAsync("/api/profile");
        Assert.Equal(HttpStatusCode.Unauthorized, rejected.StatusCode);
    }

    private sealed class TokenVersionReadCounter : DbCommandInterceptor
    {
        private int _count;

        public TaskCompletionSource ReadStarted { get; } = new(TaskCreationOptions.RunContinuationsAsynchronously);

        public int Count => Volatile.Read(ref _count);

        public void Reset() => Interlocked.Exchange(ref _count, 0);

        public override ValueTask<InterceptionResult<DbDataReader>> ReaderExecutingAsync(
            DbCommand command, CommandEventData eventData, InterceptionResult<DbDataReader> result,
            CancellationToken cancellationToken = default)
        {
            if (command.CommandText.Contains("checkrix_token_version_cache_fence_v1", StringComparison.Ordinal))
            {
                Interlocked.Increment(ref _count);
                ReadStarted.TrySetResult();
            }
            return base.ReaderExecutingAsync(command, eventData, result, cancellationToken);
        }
    }

    private static async Task<AuthResponse> SeedLoginAsync(
        PostgresTestDatabase database,
        TestWebApplicationFactory factory)
    {
        await using var context =
            database.CreateContext();

        var user = new User
        {
            Username = "http-auth-test",
            FirstName = "Http",
            LastName = "Test",
            Email = Email,
            EmailVerified = true,
            CreatedAtUtc = DateTime.UtcNow
        };

        user.PasswordHash =
            new PasswordHasher<User>()
                .HashPassword(user, Password);

        context.Users.Add(user);

        await context.SaveChangesAsync();

        return await LoginAsync(
            factory, Password);
    }

    private static async Task<AuthResponse> LoginAsync(
        TestWebApplicationFactory factory,
        string password)
    {
        await using var scope =
            factory.Services.CreateAsyncScope();

        var service = scope.ServiceProvider
            .GetRequiredService<IAuthService>();

        return await service.LoginAsync(
            new LoginRequest
            {
                Email = Email,
                Password = password
            },
            CancellationToken.None);
    }

    private static async Task<HttpResponseMessage>
        SendChangePasswordAsync(
            HttpClient client,
            string accessToken,
            string currentPassword,
            string newPassword)
    {
        using var request = new HttpRequestMessage(
            HttpMethod.Post,
            "/api/auth/change-password");

        request.Headers.Authorization =
            new AuthenticationHeaderValue(
                "Bearer",
                accessToken);

        request.Content = JsonContent.Create(
            new
            {
                currentPassword,
                newPassword
            });

        return await client.SendAsync(request);
    }

    private static string CreateAccessToken(
        int userId,
        int tokenVersion)
    {
        var claims = new[]
        {
            new Claim(
                JwtRegisteredClaimNames.Sub,
                userId.ToString()),

            new Claim(
                ClaimTypes.NameIdentifier,
                userId.ToString()),

            new Claim(
                "token_version",
                tokenVersion.ToString())
        };

        var key = new SymmetricSecurityKey(
            Encoding.UTF8.GetBytes(
                TestWebApplicationFactory.JwtSecret));

        var credentials = new SigningCredentials(
            key,
            SecurityAlgorithms.HmacSha256);

        var token = new JwtSecurityToken(
            issuer: TestWebApplicationFactory.JwtIssuer,
            audience: TestWebApplicationFactory.JwtAudience,
            claims: claims,
            expires: DateTime.UtcNow.AddMinutes(60),
            signingCredentials: credentials);

        return new JwtSecurityTokenHandler()
            .WriteToken(token);
    }
}