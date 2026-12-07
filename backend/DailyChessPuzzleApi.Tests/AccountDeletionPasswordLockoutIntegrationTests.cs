using DailyChessPuzzleApi.DTOs.Auth;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services.Interfaces;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class AccountDeletionPasswordLockoutIntegrationTests
{
    private const string Password = "a-strong-password";
    private const string WrongPassword = "wrong-password";

    private const string InvalidPassword =
        "INVALID_CURRENT_PASSWORD";

    private const string PasswordLocked =
        "ACCOUNT_DELETION_PASSWORD_LOCKED";

    [PostgresFact]
    public async Task Wrong_password_increments_persistent_counter()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        var userId = await SeedUserAsync(database);

        await AssertRejectedAsync(
            factory, userId, WrongPassword, InvalidPassword);

        var user = await ReadUserAsync(database, userId);

        Assert.Equal(1, user.AccountDeletionPasswordFailedAttempts);
        Assert.Null(user.AccountDeletionPasswordLockedUntilUtc);
    }

    [PostgresFact]
    public async Task Missing_password_does_not_increment_counter()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        var userId = await SeedUserAsync(database);

        await AssertRejectedAsync(
            factory, userId, null, "CURRENT_PASSWORD_REQUIRED");

        var user = await ReadUserAsync(database, userId);

        Assert.Equal(0, user.AccountDeletionPasswordFailedAttempts);
        Assert.Null(user.AccountDeletionPasswordLockedUntilUtc);
    }

    [PostgresFact]
    public async Task Fifth_wrong_password_locks_deletion_for_thirty_minutes()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        var userId = await SeedUserAsync(database);

        var before = DateTime.UtcNow;

        await LockAccountAsync(factory, userId);

        var after = DateTime.UtcNow;

        var user = await ReadUserAsync(database, userId);

        Assert.Equal(5, user.AccountDeletionPasswordFailedAttempts);
        Assert.NotNull(user.AccountDeletionPasswordLockedUntilUtc);

        Assert.InRange(
            user.AccountDeletionPasswordLockedUntilUtc!.Value,
            before.AddMinutes(30).AddMilliseconds(-1),
            after.AddMinutes(30));
    }

    [PostgresFact]
    public async Task Correct_password_is_rejected_during_lockout()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        var userId = await SeedUserAsync(database);

        await LockAccountAsync(factory, userId);

        var before = await ReadUserAsync(database, userId);

        await AssertRejectedAsync(
            factory, userId, Password, PasswordLocked);

        await AssertRejectedAsync(
            factory, userId, WrongPassword, PasswordLocked);

        var after = await ReadUserAsync(database, userId);

        Assert.Equal(5, after.AccountDeletionPasswordFailedAttempts);

        Assert.Equal(
            before.AccountDeletionPasswordLockedUntilUtc,
            after.AccountDeletionPasswordLockedUntilUtc);
    }

    [PostgresFact]
    public async Task Lockout_survives_application_restart()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await SeedUserAsync(database);

        using (var firstFactory =
            new TestWebApplicationFactory(database))
        {
            await LockAccountAsync(firstFactory, userId);
        }

        using var secondFactory =
            new TestWebApplicationFactory(database);

        await AssertRejectedAsync(
            secondFactory, userId, Password, PasswordLocked);

        var user = await ReadUserAsync(database, userId);

        Assert.Equal(5, user.AccountDeletionPasswordFailedAttempts);
        Assert.NotNull(user.AccountDeletionPasswordLockedUntilUtc);
    }

    [PostgresFact]
    public async Task Expired_lockout_resets_failed_attempt_counter()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        var userId = await SeedUserAsync(database);

        await LockAccountAsync(factory, userId);

        await ExpireLockoutAsync(database, userId);

        await AssertRejectedAsync(
            factory, userId, WrongPassword, InvalidPassword);

        var user = await ReadUserAsync(database, userId);

        Assert.Equal(1, user.AccountDeletionPasswordFailedAttempts);
        Assert.Null(user.AccountDeletionPasswordLockedUntilUtc);
    }

    [PostgresFact]
    public async Task Correct_password_deletes_account_after_lockout_expires()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        var userId = await SeedUserAsync(database);

        await LockAccountAsync(factory, userId);

        await ExpireLockoutAsync(database, userId);

        await DeleteAsync(factory, userId, Password);

        await using var context = database.CreateContext();

        Assert.False(await context.Users
            .AnyAsync(x => x.Id == userId));
    }

    [PostgresFact]
    public async Task Concurrent_wrong_passwords_preserve_attempt_counter()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        var userId = await SeedUserAsync(database);

        var tasks = Enumerable.Range(0, 5)
            .Select(async _ =>
            {
                var exception = await Assert.ThrowsAsync<AppException>(
                    () => DeleteAsync(factory, userId, WrongPassword));

                return exception.ErrorCode;
            })
            .ToArray();

        var errors = await Task.WhenAll(tasks)
            .WaitAsync(TimeSpan.FromSeconds(40));

        Assert.Equal(4, errors.Count(x => x == InvalidPassword));
        Assert.Single(errors, x => x == PasswordLocked);

        var user = await ReadUserAsync(database, userId);

        Assert.Equal(5, user.AccountDeletionPasswordFailedAttempts);
        Assert.NotNull(user.AccountDeletionPasswordLockedUntilUtc);
    }

    // --------------------------------------------------
    // HELPERS
    // --------------------------------------------------

    [PostgresFact]
    public async Task Normal_login_remains_available_during_deletion_lockout()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        var userId = await SeedUserAsync(database);

        await LockAccountAsync(factory, userId);

        var before = await ReadUserAsync(database, userId);

        await using var scope =
            factory.Services.CreateAsyncScope();

        var service = scope.ServiceProvider
            .GetRequiredService<IAuthService>();

        var login = await service.LoginAsync(
            new LoginRequest
            {
                Email = "lockout@example.test",
                Password = Password
            },
            CancellationToken.None);

        Assert.Equal(userId, login.UserId);
        Assert.False(string.IsNullOrWhiteSpace(login.AccessToken));
        Assert.False(string.IsNullOrWhiteSpace(login.RefreshToken));

        var after = await ReadUserAsync(database, userId);

        Assert.Equal(
            5,
            after.AccountDeletionPasswordFailedAttempts);

        Assert.Equal(
            before.AccountDeletionPasswordLockedUntilUtc,
            after.AccountDeletionPasswordLockedUntilUtc);

        await AssertRejectedAsync(
            factory, userId, Password, PasswordLocked);
    }

    private static async Task<int> SeedUserAsync(
        PostgresTestDatabase database)
    {
        await using var context = database.CreateContext();

        var user = new User
        {
            Username = "lockout-test",
            FirstName = "Lockout",
            LastName = "Test",
            Email = "lockout@example.test",
            EmailVerified = true,
            CreatedAtUtc = DateTime.UtcNow
        };

        user.PasswordHash = new PasswordHasher<User>()
            .HashPassword(user, Password);

        context.Users.Add(user);

        await context.SaveChangesAsync();

        return user.Id;
    }

    private static async Task<User> ReadUserAsync(
        PostgresTestDatabase database,
        int userId)
    {
        await using var context = database.CreateContext();

        return await context.Users
            .AsNoTracking()
            .SingleAsync(x => x.Id == userId);
    }

    private static async Task DeleteAsync(
        TestWebApplicationFactory factory,
        int userId,
        string? password)
    {
        await using var scope =
            factory.Services.CreateAsyncScope();

        var service = scope.ServiceProvider
            .GetRequiredService<IAuthService>();

        await service.DeleteAccountAsync(
            userId,
            new DeleteAccountRequest
            {
                CurrentPassword = password
            },
            CancellationToken.None);
    }

    private static async Task AssertRejectedAsync(
        TestWebApplicationFactory factory,
        int userId,
        string? password,
        string expectedErrorCode)
    {
        var exception = await Assert.ThrowsAsync<AppException>(
            () => DeleteAsync(factory, userId, password));

        Assert.Equal(expectedErrorCode, exception.ErrorCode);
    }

    private static async Task LockAccountAsync(
        TestWebApplicationFactory factory,
        int userId)
    {
        for (var i = 0; i < 4; i++)
        {
            await AssertRejectedAsync(
                factory, userId, WrongPassword, InvalidPassword);
        }

        await AssertRejectedAsync(
            factory, userId, WrongPassword, PasswordLocked);
    }

    private static async Task ExpireLockoutAsync(
        PostgresTestDatabase database,
        int userId)
    {
        await using var context = database.CreateContext();

        var user = await context.Users
            .SingleAsync(x => x.Id == userId);

        user.AccountDeletionPasswordLockedUntilUtc =
            DateTime.UtcNow.AddSeconds(-1);

        await context.SaveChangesAsync();
    }
}