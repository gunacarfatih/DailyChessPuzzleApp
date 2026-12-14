using System.Net;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Battle;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class BattleInvitationIntegrationTests
{
    private static async Task<int[]> SeedUsersAsync(
        ApplicationDbContext context)
    {
        var users = Enumerable.Range(1, 3)
            .Select(i => new User
            {
                Username = $"invitation-user-{i}",
                FirstName = "Battle",
                LastName = $"Player{i}",
                Email = $"invitation-user-{i}@example.test",
                PasswordHash = "test-password-hash",
                EmailVerified = true,
                CreatedAtUtc = DateTime.UtcNow
            })
            .ToArray();

        context.Users.AddRange(users);
        await context.SaveChangesAsync();

        return users.Select(x => x.Id).ToArray();
    }

    private static BattleInvitationRequest Request()
        => new()
        {
            Username = "invitation-user-2",
            PublicId = new string('a', 43),
            DurationSeconds = 180,
            MatchType = BattleMatchType.Friendly
        };

    [PostgresRedisFact]
    public async Task Self_invitation_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var redis =
            await RedisTestDatabase.CreateAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var scope = factory.Services.CreateScope();

        var context = scope.ServiceProvider
            .GetRequiredService<ApplicationDbContext>();

        var users = await SeedUsersAsync(context);

        var service = scope.ServiceProvider
            .GetRequiredService<BattleInvitationService>();

        await Assert.ThrowsAsync<AppException>(
            () => service.SendAsync(
                users[0], users[0], Request()));

        Assert.Empty(
            await context.BattleInvitations.ToListAsync());
    }

    [PostgresRedisFact]
    public async Task Non_friend_cannot_send_battle_invitation()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var redis =
            await RedisTestDatabase.CreateAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var scope = factory.Services.CreateScope();

        var context = scope.ServiceProvider
            .GetRequiredService<ApplicationDbContext>();

        var users = await SeedUsersAsync(context);

        var service = scope.ServiceProvider
            .GetRequiredService<BattleInvitationService>();

        await Assert.ThrowsAsync<AppException>(
            () => service.SendAsync(
                users[0], users[1], Request()));

        Assert.Empty(
            await context.BattleInvitations.ToListAsync());
    }

    [PostgresRedisFact]
    public async Task Guest_cannot_access_active_battle()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var client = factory.CreateClient();

        var response = await client.GetAsync(
            "/api/battle/active");

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }

    [PostgresRedisFact]
    public async Task Guest_cannot_access_battle_profile()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(
            database, RedisTestDatabase.ConnectionString);

        using var client = factory.CreateClient();

        var response = await client.GetAsync(
            "/api/battle/profile");

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }
}