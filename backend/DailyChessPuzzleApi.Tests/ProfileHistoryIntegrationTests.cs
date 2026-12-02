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
public sealed class ProfileHistoryIntegrationTests
{
    private const string HistoryPath = "/api/profile/history";

    [PostgresFact]
    public async Task History_uses_default_pagination()
    {
        await using var db =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();

        var user = await LoginAsync(db, factory);

        var ids = await SeedHistoryAsync(
            db, user.UserId, 25);

        var history = await GetHistoryAsync(client, user);

        AssertPage(history, 1, 20, 25, 20);

        Assert.Equal(
            ids.Reverse().Take(20).ToArray(),
            ItemIds(history));
    }

    [PostgresFact]
    public async Task History_clamps_non_positive_page_number()
    {
        await using var db =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();

        var user = await LoginAsync(db, factory);

        await SeedHistoryAsync(db, user.UserId, 3);

        foreach (var page in new[] { 0, -1, int.MinValue })
        {
            var history = await GetHistoryAsync(
                client, user,
                $"?page={page}&pageSize=2");

            AssertPage(history, 1, 2, 3, 2);
        }
    }

    [PostgresFact]
    public async Task History_clamps_non_positive_page_size()
    {
        await using var db =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();

        var user = await LoginAsync(db, factory);

        await SeedHistoryAsync(db, user.UserId, 3);

        foreach (var pageSize in new[] { 0, -1, int.MinValue })
        {
            var history = await GetHistoryAsync(
                client, user,
                $"?page=1&pageSize={pageSize}");

            AssertPage(history, 1, 1, 3, 1);
        }
    }

    [PostgresFact]
    public async Task History_limits_page_size_to_fifty()
    {
        await using var db =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();

        var user = await LoginAsync(db, factory);

        var ids = await SeedHistoryAsync(
            db, user.UserId, 55);

        var history = await GetHistoryAsync(
            client, user,
            $"?page=1&pageSize={int.MaxValue}");

        AssertPage(history, 1, 50, 55, 50);

        Assert.Equal(
            ids.Reverse().Take(50).ToArray(),
            ItemIds(history));
    }

    [PostgresFact]
    public async Task History_limits_page_number_to_ten_thousand()
    {
        await using var db =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();

        var user = await LoginAsync(db, factory);

        await SeedHistoryAsync(db, user.UserId, 3);

        var history = await GetHistoryAsync(
            client, user,
            $"?page={int.MaxValue}&pageSize=50");

        AssertPage(history, 10000, 50, 3, 0);
    }

    [PostgresFact]
    public async Task History_pages_do_not_overlap_or_omit_records()
    {
        await using var db =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();

        var user = await LoginAsync(db, factory);

        var ids = await SeedHistoryAsync(
            db, user.UserId, 47);

        var first = await GetHistoryAsync(
            client, user, "?page=1&pageSize=20");

        var second = await GetHistoryAsync(
            client, user, "?page=2&pageSize=20");

        var third = await GetHistoryAsync(
            client, user, "?page=3&pageSize=20");

        AssertPage(first, 1, 20, 47, 20);
        AssertPage(second, 2, 20, 47, 20);
        AssertPage(third, 3, 20, 47, 7);

        var combined = ItemIds(first)
            .Concat(ItemIds(second))
            .Concat(ItemIds(third))
            .ToArray();

        Assert.Equal(47, combined.Length);
        Assert.Equal(47, combined.Distinct().Count());

        Assert.Equal(
            ids.Reverse().ToArray(),
            combined);
    }

    [PostgresFact]
    public async Task History_orders_equal_timestamps_by_descending_id()
    {
        await using var db =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();

        var user = await LoginAsync(db, factory);

        var ids = await SeedHistoryAsync(
            db,
            user.UserId,
            count: 12,
            sameTimestamp: true);

        var first = await GetHistoryAsync(
            client, user, "?page=1&pageSize=5");

        var second = await GetHistoryAsync(
            client, user, "?page=2&pageSize=5");

        var third = await GetHistoryAsync(
            client, user, "?page=3&pageSize=5");

        AssertPage(first, 1, 5, 12, 5);
        AssertPage(second, 2, 5, 12, 5);
        AssertPage(third, 3, 5, 12, 2);

        var combined = ItemIds(first)
            .Concat(ItemIds(second))
            .Concat(ItemIds(third))
            .ToArray();

        Assert.Equal(
            ids.OrderByDescending(x => x).ToArray(),
            combined);

        var repeated = await GetHistoryAsync(
            client, user, "?page=1&pageSize=5");

        Assert.Equal(
            ItemIds(first),
            ItemIds(repeated));
    }

    [PostgresFact]
    public async Task History_orders_by_submission_time_before_id()
    {
        await using var db =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();

        var user = await LoginAsync(db, factory);

        var ids = await SeedHistoryAsync(
            db, user.UserId, 3);

        await using (var context = db.CreateContext())
        {
            var oldestId = ids[0];

            var attempt = await context.PuzzleAttempts
                .SingleAsync(x => x.Id == oldestId);

            attempt.SubmittedAtUtc = DateTime.UtcNow;

            await context.SaveChangesAsync();
        }

        var history = await GetHistoryAsync(client, user);

        AssertPage(history, 1, 20, 3, 3);

        Assert.Equal(
            new[] { ids[0], ids[2], ids[1] },
            ItemIds(history));
    }

    [PostgresFact]
    public async Task History_returns_empty_page_beyond_available_records()
    {
        await using var db =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();

        var user = await LoginAsync(db, factory);

        await SeedHistoryAsync(db, user.UserId, 7);

        var history = await GetHistoryAsync(
            client, user, "?page=3&pageSize=5");

        AssertPage(history, 3, 5, 7, 0);
    }

    [PostgresFact]
    public async Task History_total_is_independent_of_page_size()
    {
        await using var db =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();

        var user = await LoginAsync(db, factory);

        await SeedHistoryAsync(db, user.UserId, 23);

        foreach (var size in new[] { 1, 5, 10, 20, 50 })
        {
            var history = await GetHistoryAsync(
                client, user,
                $"?page=1&pageSize={size}");

            AssertPage(
                history,
                1,
                size,
                23,
                Math.Min(size, 23));
        }
    }

    [PostgresFact]
    public async Task History_returns_zero_xp_when_progress_is_missing()
    {
        await using var db =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();

        var user = await LoginAsync(db, factory);

        var ids = await SeedHistoryAsync(
            db, user.UserId, 2);

        await using (var context = db.CreateContext())
        {
            var progress = await context.ProfileProgress
                .SingleAsync(x =>
                    x.UserId == user.UserId &&
                    x.PuzzleAttemptId == ids[0]);

            context.ProfileProgress.Remove(progress);

            await context.SaveChangesAsync();
        }

        var history = await GetHistoryAsync(client, user);

        AssertPage(history, 1, 20, 2, 2);

        var items = Items(history);

        var withoutProgress = Assert.Single(
            items, x => Number(x, "id") == ids[0]);

        var withProgress = Assert.Single(
            items, x => Number(x, "id") == ids[1]);

        Assert.Equal(0, Number(withoutProgress, "xp"));
        Assert.Equal(175, Number(withProgress, "xp"));

        Assert.Equal(
            "daily",
            withoutProgress.GetProperty("kind").GetString());

        await using var verification = db.CreateContext();

        Assert.Equal(
            1,
            await verification.ProfileProgress.CountAsync(
                x => x.UserId == user.UserId));
    }

    [PostgresFact]
    public async Task History_pagination_excludes_other_users_records()
    {
        await using var db =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();

        var owner = await LoginAsync(
            db, factory, "owner");

        var other = await LoginAsync(
            db, factory, "other");

        var ownerIds = await SeedHistoryAsync(
            db, owner.UserId, 7);

        var otherIds = await SeedHistoryAsync(
            db, other.UserId, 15);

        var ownerFirst = await GetHistoryAsync(
            client, owner, "?page=1&pageSize=5");

        var ownerSecond = await GetHistoryAsync(
            client, owner, "?page=2&pageSize=5");

        var otherHistory = await GetHistoryAsync(
            client, other, "?page=1&pageSize=50");

        AssertPage(ownerFirst, 1, 5, 7, 5);
        AssertPage(ownerSecond, 2, 5, 7, 2);
        AssertPage(otherHistory, 1, 50, 15, 15);

        var actualOwnerIds = ItemIds(ownerFirst)
            .Concat(ItemIds(ownerSecond))
            .ToArray();

        Assert.Equal(
            ownerIds.Reverse().ToArray(),
            actualOwnerIds);

        Assert.Equal(
            otherIds.Reverse().ToArray(),
            ItemIds(otherHistory));

        Assert.Empty(
            actualOwnerIds.Intersect(otherIds));
    }

    // ---------------------------------------------------------
    // HELPERS
    // ---------------------------------------------------------

    private static int Number(
        JsonElement element,
        string name)
    {
        return element.GetProperty(name).GetInt32();
    }

    private static JsonElement[] Items(
        JsonElement history)
    {
        return history
            .GetProperty("items")
            .EnumerateArray()
            .ToArray();
    }

    private static int[] ItemIds(
        JsonElement history)
    {
        return Items(history)
            .Select(x => Number(x, "id"))
            .ToArray();
    }

    private static void AssertPage(
        JsonElement history,
        int page,
        int pageSize,
        int total,
        int itemCount)
    {
        Assert.Equal(page, Number(history, "page"));
        Assert.Equal(pageSize, Number(history, "pageSize"));
        Assert.Equal(total, Number(history, "total"));
        Assert.Equal(itemCount, Items(history).Length);
    }

    private static async Task<AuthResponse> LoginAsync(
        PostgresTestDatabase db,
        TestWebApplicationFactory factory,
        string suffix = "owner")
    {
        const string password = "a-strong-password";

        var email =
            $"history-{suffix}@example.test";

        await using (var context = db.CreateContext())
        {
            var user = new User
            {
                Username = $"history-{suffix}",
                FirstName = "History",
                LastName = "Test",
                Email = email,
                EmailVerified = true,
                CreatedAtUtc = DateTime.UtcNow.AddDays(-400)
            };

            user.PasswordHash =
                new PasswordHasher<User>()
                    .HashPassword(user, password);

            context.Users.Add(user);

            await context.SaveChangesAsync();
        }

        await using var scope =
            factory.Services.CreateAsyncScope();

        return await scope.ServiceProvider
            .GetRequiredService<IAuthService>()
            .LoginAsync(
                new LoginRequest
                {
                    Email = email,
                    Password = password
                },
                CancellationToken.None);
    }

    private static async Task<JsonElement> GetHistoryAsync(
        HttpClient client,
        AuthResponse user,
        string query = "")
    {
        using var request = new HttpRequestMessage(
            HttpMethod.Get,
            HistoryPath + query);

        request.Headers.Authorization =
            new AuthenticationHeaderValue(
                "Bearer",
                user.AccessToken);

        using var response =
            await client.SendAsync(request);

        var body =
            await response.Content.ReadAsStringAsync();

        Assert.True(
            response.StatusCode == HttpStatusCode.OK,
            $"{request.RequestUri}: {response.StatusCode}: {body}");

        using var json = JsonDocument.Parse(body);

        Assert.True(
            json.RootElement
                .GetProperty("success")
                .GetBoolean());

        return json.RootElement
            .GetProperty("data")
            .Clone();
    }

    private static async Task<int[]> SeedHistoryAsync(
        PostgresTestDatabase db,
        int userId,
        int count,
        bool sameTimestamp = false)
    {
        await using var context = db.CreateContext();

        var today = DateOnly.FromDateTime(
            DateTime.UtcNow);

        var sharedTimestamp = today.ToDateTime(
            new TimeOnly(0, 0),
            DateTimeKind.Utc);

        var ids = new List<int>(count);

        for (var index = 0; index < count; index++)
        {
            var playedOn = today.AddDays(
                -(count - index));

            var submittedAtUtc = sameTimestamp
                ? sharedTimestamp
                : playedOn.ToDateTime(
                    new TimeOnly(12, 0),
                    DateTimeKind.Utc);

            var puzzle = new Puzzle
            {
                LichessPuzzleId =
                    Guid.NewGuid().ToString("N"),

                Fen = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",

                Moves = "e2e4 e7e5",
                Rating = 1200,
                Popularity = 100,
                Themes = "opening",
                IsActive = true
            };

            var attempt = new PuzzleAttempt
            {
                UserId = userId,
                Puzzle = puzzle,
                PlayedOn = playedOn,
                SubmittedAtUtc = submittedAtUtc,
                Seconds = 20,
                WrongMoves = 0,
                UsedHint = false,
                Score = 500m,
                CountryCode = "TR"
            };

            var progress = new ProfileProgress
            {
                UserId = userId,
                PuzzleAttempt = attempt,
                Kind = "daily",
                PlayedOn = playedOn,
                CreatedAtUtc = submittedAtUtc,
                Xp = 175,
                DifficultyBonus = 25,
                WrongMoves = 0,
                UsedHint = false
            };

            context.Puzzles.Add(puzzle);
            context.PuzzleAttempts.Add(attempt);
            context.ProfileProgress.Add(progress);

            await context.SaveChangesAsync();

            ids.Add(attempt.Id);
        }

        return ids.ToArray();
    }
}