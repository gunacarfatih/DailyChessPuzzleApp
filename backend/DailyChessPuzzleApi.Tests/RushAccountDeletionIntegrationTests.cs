using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using DailyChessPuzzleApi.DTOs.Auth;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Rush;
using DailyChessPuzzleApi.Services.Interfaces;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class RushAccountDeletionIntegrationTests
{
    [PostgresFact]
    public async Task Account_deletion_removes_results_and_queues_invalidation()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        const string password = "a-strong-password";
        const string email = "rush-delete@example.test";

        int userId;

        await using (var context = database.CreateContext())
        {
            var user = new User
            {
                Username = "rush-delete",
                FirstName = "Rush",
                LastName = "Delete",
                Email = email,
                EmailVerified = true,
                CountryCode = "TR",
                CreatedAtUtc = DateTime.UtcNow
            };

            user.PasswordHash = new PasswordHasher<User>()
                .HashPassword(user, password);

            context.Users.Add(user);
            await context.SaveChangesAsync();

            userId = user.Id;

            var now = DateTime.UtcNow;

            foreach (var duration in new[] { 180, 300 })
            {
                context.RushResults.Add(new RushResult
                {
                    SessionId = Guid.NewGuid(),
                    UserId = userId,
                    CountryCode = "TR",
                    DurationSeconds = duration,
                    Score = 20,
                    WrongMoves = 0,
                    CompletionReason = RushSessionStatus.TimeExpired,
                    StartedAtUtc = now.AddSeconds(-duration),
                    CompletedAtUtc = now,
                    PlayedOn = DateOnly.FromDateTime(now)
                });
            }

            await context.SaveChangesAsync();
        }

        await using var scope =
            factory.Services.CreateAsyncScope();

        var auth = scope.ServiceProvider
            .GetRequiredService<IAuthService>();

        var login = await auth.LoginAsync(
            new LoginRequest
            {
                Email = email,
                Password = password
            },
            CancellationToken.None);

        using var request = new HttpRequestMessage(
            HttpMethod.Delete, "/api/auth/account");

        request.Headers.Authorization =
            new AuthenticationHeaderValue(
                "Bearer", login.AccessToken);

        request.Content = JsonContent.Create(
            new { currentPassword = password });

        using var response = await client.SendAsync(request);

        Assert.True(
            response.StatusCode == HttpStatusCode.OK,
            await response.Content.ReadAsStringAsync());

        await using var verify = database.CreateContext();

        Assert.False(await verify.Users
            .AnyAsync(x => x.Id == userId));

        Assert.False(await verify.RushResults
            .AnyAsync(x => x.UserId == userId));

        var outboxes = await verify.RushLeaderboardOutboxes
            .Where(x => x.CountryCode == "TR")
            .ToListAsync();

        Assert.Equal(2, outboxes.Count);

        Assert.Contains(outboxes, x => x.DurationSeconds == 180);
        Assert.Contains(outboxes, x => x.DurationSeconds == 300);
    }
}