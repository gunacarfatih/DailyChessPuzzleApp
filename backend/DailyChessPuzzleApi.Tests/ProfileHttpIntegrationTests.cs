using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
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
public sealed class ProfileHttpIntegrationTests
{
    private static readonly Dictionary<string, int> Goals = new()
    {
        ["first_solve"] = 1,
        ["daily_10"] = 10,
        ["daily_50"] = 50,
        ["daily_100"] = 100,
        ["daily_365"] = 365,
        ["streak_3"] = 3,
        ["streak_7"] = 7,
        ["streak_14"] = 14,
        ["streak_30"] = 30,
        ["streak_60"] = 60,
        ["streak_100"] = 100,
        ["bonus_1"] = 1,
        ["bonus_10"] = 10,
        ["bonus_50"] = 50,
        ["perfect_1"] = 1,
        ["perfect_10"] = 10,
        ["perfect_50"] = 50,
        ["solves_25"] = 25,
        ["solves_250"] = 250,
        ["solves_1000"] = 1000,
        ["xp_500"] = 500,
        ["xp_2500"] = 2500,
        ["xp_10000"] = 10000,
        ["xp_50000"] = 50000,
        ["hard_1"] = 1,
        ["hard_10"] = 10,
        ["hard_50"] = 50,
        ["no_hint_25"] = 25,
        ["no_wrong_25"] = 25,
        ["mixed_10"] = 10
    };

    [PostgresFact]
    public async Task Anonymous_profile_endpoints_are_rejected()
    {
        await using var db = await PostgresTestDatabase.CreateAsync();
        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();
        foreach (var path in new[] { "/api/profile", "/api/profile/history", "/api/profile/history/1/watch" })
        {
            using var response = await client.GetAsync(path);
            Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
        }
    }

    [PostgresFact]
    public async Task New_user_has_empty_profile_and_complete_locked_catalog()
    {
        await using var db = await PostgresTestDatabase.CreateAsync();
        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();
        var user = await LoginAsync(db, factory);
        var profile = await GetAsync(client, user, "/api/profile");
        AssertEmptyProfile(profile);
        var achievements = Catalog(profile);
        Assert.All(achievements.Values, a =>
        {
            Assert.False(a.GetProperty("unlocked").GetBoolean());
            Assert.Equal(0, Number(a, "progress"));
            Assert.Equal(JsonValueKind.Null, a.GetProperty("unlockedAtUtc").ValueKind);
        });
        var history = await GetAsync(client, user, "/api/profile/history");
        Assert.Equal(0, Number(history, "total"));
        Assert.Empty(history.GetProperty("items").EnumerateArray());
    }

    [PostgresFact]
    public async Task Daily_completion_returns_correct_profile_and_unlock_dates()
    {
        await using var db = await PostgresTestDatabase.CreateAsync();
        await SeedPuzzlesAsync(db);
        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();
        var user = await LoginAsync(db, factory);
        await CompleteDailyAsync(db, client, user);
        var profile = await GetAsync(client, user, "/api/profile");
        AssertStats(profile, 175, 1, 1, 0, 0, 0.875);
        Assert.Equal(1, Number(profile, "currentStreak"));
        Assert.Equal(1, Number(profile, "bestStreak"));
        var achievements = Catalog(profile);
        await AssertUnlocksAsync(db, user, achievements, "first_solve", "perfect_1");
        Assert.Equal(175, Number(achievements["xp_500"], "progress"));
        Assert.Equal(1, Number(achievements["daily_10"], "progress"));
    }

    [PostgresFact]
    public async Task Bonus_completion_updates_profile_without_changing_daily_unlock_dates()
    {
        await using var db = await PostgresTestDatabase.CreateAsync();
        await SeedPuzzlesAsync(db);
        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();
        var user = await LoginAsync(db, factory);
        await CompleteDailyAsync(db, client, user);
        var before = Catalog(await GetAsync(client, user, "/api/profile"));
        await PostAsync(client, user, "bonus/start");
        await PostAsync(client, user, "bonus/move", new { uci = "e7e5", expectedMoveIndex = 1 });
        await PostAsync(client, user, "bonus/submit");
        var profile = await GetAsync(client, user, "/api/profile");
        AssertStats(profile, 375, 2, 1, 1, 1, 0.7);
        Assert.Equal(1, Number(profile, "bestStreak"));
        Assert.Equal(1, Number(profile, "currentStreak"));
        var after = Catalog(profile);
        await AssertUnlocksAsync(db, user, after, "bonus_1", "first_solve", "hard_1", "perfect_1");
        foreach (var id in new[] { "first_solve", "perfect_1" })
            Assert.Equal(before[id].GetProperty("unlockedAtUtc").GetDateTime(), after[id].GetProperty("unlockedAtUtc").GetDateTime());
        Assert.Equal(375, Number(after["xp_500"], "progress"));
        Assert.Equal(1, Number(after["mixed_10"], "progress"));
        var history = await GetAsync(client, user, "/api/profile/history");
        Assert.Equal(2, Number(history, "total"));
        var items = history.GetProperty("items").EnumerateArray().ToArray();
        Assert.Equal(175, Number(Assert.Single(items.Where(x => x.GetProperty("kind").GetString() == "daily")), "xp"));
        Assert.Equal(200, Number(Assert.Single(items.Where(x => x.GetProperty("kind").GetString() == "bonus")), "xp"));
    }

    [PostgresFact]
    public async Task Profile_preserves_unlocked_achievements_after_progress_correction()
    {
        await using var db = await PostgresTestDatabase.CreateAsync();
        await SeedPuzzlesAsync(db);
        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();
        var user = await LoginAsync(db, factory);
        await CompleteDailyAsync(db, client, user);
        var before = Catalog(await GetAsync(client, user, "/api/profile"));
        await using (var context = db.CreateContext())
        {
            context.ProfileProgress.Remove(await context.ProfileProgress.SingleAsync(x => x.UserId == user.UserId));
            await context.SaveChangesAsync();
        }
        var profile = await GetAsync(client, user, "/api/profile");
        AssertStats(profile, 0, 1, 0, 0, 0, 0);
        Assert.Equal(1, Number(profile, "currentStreak"));
        Assert.Equal(1, Number(profile, "bestStreak"));
        var after = Catalog(profile);
        await AssertUnlocksAsync(db, user, after, "first_solve", "perfect_1");
        foreach (var id in new[] { "first_solve", "perfect_1" })
            Assert.Equal(before[id].GetProperty("unlockedAtUtc").GetDateTime(), after[id].GetProperty("unlockedAtUtc").GetDateTime());
    }

    [PostgresFact]
    public async Task Profile_history_and_watch_are_isolated_by_user()
    {
        await using var db = await PostgresTestDatabase.CreateAsync();
        await SeedPuzzlesAsync(db);
        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();
        var owner = await LoginAsync(db, factory);
        var other = await LoginAsync(db, factory, "other");
        await CompleteDailyAsync(db, client, owner);
        var profile = await GetAsync(client, other, "/api/profile");
        AssertEmptyProfile(profile);
        await AssertUnlocksAsync(db, other, Catalog(profile));
        var history = await GetAsync(client, owner, "/api/profile/history");
        Assert.Equal(1, Number(history, "total"));
        var item = Assert.Single(history.GetProperty("items").EnumerateArray());
        var id = Number(item, "id");
        Assert.Equal(175, Number(item, "xp"));
        var otherHistory = await GetAsync(client, other, "/api/profile/history");
        Assert.Equal(0, Number(otherHistory, "total"));
        Assert.Empty(otherHistory.GetProperty("items").EnumerateArray());
        var path = $"/api/profile/history/{id}/watch";
        var watch = await GetAsync(client, owner, path);
        Assert.Equal(id, Number(watch, "id"));
        Assert.Equal("e2e4 e7e5", watch.GetProperty("moves").GetString());
        Assert.False(string.IsNullOrWhiteSpace(watch.GetProperty("fen").GetString()));
        using var denied = await SendAsync(client, other, HttpMethod.Get, path);
        Assert.Equal(HttpStatusCode.NotFound, denied.StatusCode);
        using var json = JsonDocument.Parse(await denied.Content.ReadAsStringAsync());
        Assert.Equal("PROFILE_ATTEMPT_NOT_FOUND", json.RootElement.GetProperty("errorCode").GetString());
    }

    [PostgresFact]
    public async Task Profile_get_does_not_recreate_missing_achievement_or_change_progress()
    {
        await using var db = await PostgresTestDatabase.CreateAsync();
        await SeedPuzzlesAsync(db);
        using var factory = new TestWebApplicationFactory(db);
        using var client = factory.CreateClient();
        var user = await LoginAsync(db, factory);
        await CompleteDailyAsync(db, client, user);
        long progressId;
        DateTime originalDate;
        await using (var context = db.CreateContext())
        {
            progressId = (await context.ProfileProgress.SingleAsync()).Id;
            var first = await context.UserAchievements.SingleAsync(x => x.AchievementId == "first_solve");
            context.UserAchievements.Remove(first);
            originalDate = (await context.UserAchievements.SingleAsync(x => x.AchievementId == "perfect_1")).UnlockedAtUtc;
            await context.SaveChangesAsync();
        }
        for (var i = 0; i < 2; i++)
        {
            var profile = await GetAsync(client, user, "/api/profile");
            Assert.Equal(175, Number(profile, "xp"));
            var achievements = Catalog(profile);
            Assert.False(achievements["first_solve"].GetProperty("unlocked").GetBoolean());
            Assert.Equal(1, Number(achievements["first_solve"], "progress"));
            await AssertUnlocksAsync(db, user, achievements, "perfect_1");
        }
        await using var verify = db.CreateContext();
        var progress = await verify.ProfileProgress.SingleAsync();
        Assert.Equal(progressId, progress.Id);
        Assert.Equal(175, progress.Xp);
        var achievement = await verify.UserAchievements.SingleAsync();
        Assert.Equal("perfect_1", achievement.AchievementId);
        Assert.Equal(originalDate, achievement.UnlockedAtUtc);
        Assert.Single(await verify.PuzzleAttempts.ToListAsync());
    }

    private static int Number(JsonElement element, string name) => element.GetProperty(name).GetInt32();

    private static void AssertEmptyProfile(JsonElement profile)
    {
        AssertStats(profile, 0, 1, 0, 0, 0, 0);
        foreach (var key in new[] { "currentStreak", "bestStreak", "averageSeconds" })
            Assert.Equal(0, Number(profile, key));
        Assert.Equal(0d, profile.GetProperty("averageWrongMoves").GetDouble());
    }

    private static void AssertStats(JsonElement profile, int xp, int level, int daily, int bonus, int hard, double progress)
    {
        Assert.Equal(xp, Number(profile, "xp"));
        Assert.Equal(level, Number(profile, "level"));
        Assert.Equal("Bronze", profile.GetProperty("rank").GetString());
        Assert.Equal(daily, Number(profile, "dailySolved"));
        Assert.Equal(bonus, Number(profile, "bonusSolved"));
        Assert.Equal(hard, Number(profile, "hardSolved"));
        foreach (var key in new[] { "solved", "perfect", "noHint", "noWrong" })
            Assert.Equal(daily + bonus, Number(profile, key));
        Assert.Equal(progress, profile.GetProperty("levelProgress").GetDouble(), 8);
    }

    private static Dictionary<string, JsonElement> Catalog(JsonElement profile)
    {
        Assert.Equal(30, Number(profile, "achievementCount"));
        var result = profile.GetProperty("achievements").EnumerateArray().ToDictionary(x => x.GetProperty("id").GetString()!);
        Assert.Equal(Goals.Keys.Order().ToArray(), result.Keys.Order().ToArray());
        foreach (var (id, goal) in Goals)
        {
            var a = result[id];
            Assert.Equal(goal, Number(a, "goal"));
            Assert.InRange(Number(a, "progress"), 0, goal);
            Assert.False(string.IsNullOrWhiteSpace(a.GetProperty("title").GetString()));
            Assert.False(string.IsNullOrWhiteSpace(a.GetProperty("description").GetString()));
        }
        return result;
    }

    private static async Task AssertUnlocksAsync(PostgresTestDatabase db, AuthResponse user, Dictionary<string, JsonElement> catalog, params string[] expected)
    {
        await using var context = db.CreateContext();
        var stored = await context.UserAchievements.AsNoTracking().Where(x => x.UserId == user.UserId).ToDictionaryAsync(x => x.AchievementId, x => x.UnlockedAtUtc);
        Assert.Equal(expected.Order().ToArray(), stored.Keys.Order().ToArray());
        foreach (var (id, a) in catalog)
        {
            var unlocked = stored.TryGetValue(id, out var date);
            Assert.Equal(unlocked, a.GetProperty("unlocked").GetBoolean());
            if (unlocked)
            {
                Assert.Equal(Goals[id], Number(a, "progress"));
                Assert.Equal(date, a.GetProperty("unlockedAtUtc").GetDateTime());
            }
            else Assert.Equal(JsonValueKind.Null, a.GetProperty("unlockedAtUtc").ValueKind);
        }
    }

    private static async Task<AuthResponse> LoginAsync(PostgresTestDatabase db, TestWebApplicationFactory factory, string suffix = "owner")
    {
        const string password = "a-strong-password";
        var email = $"profile-{suffix}@example.test";
        await using (var context = db.CreateContext())
        {
            var user = new User { Username = $"profile-{suffix}", FirstName = "Profile", LastName = "Test", Email = email, EmailVerified = true, CreatedAtUtc = DateTime.UtcNow };
            user.PasswordHash = new PasswordHasher<User>().HashPassword(user, password);
            context.Users.Add(user);
            await context.SaveChangesAsync();
        }
        await using var scope = factory.Services.CreateAsyncScope();
        return await scope.ServiceProvider.GetRequiredService<IAuthService>().LoginAsync(new LoginRequest { Email = email, Password = password }, CancellationToken.None);
    }

    private static async Task SeedPuzzlesAsync(PostgresTestDatabase db)
    {
        await db.SeedDailyPuzzleAsync(PuzzleAudience.Registered);
        await using var context = db.CreateContext();
        context.Puzzles.Add(new Puzzle { LichessPuzzleId = "profile-bonus", Fen = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", Moves = "e2e4 e7e5", Rating = 2600, Popularity = 100, Themes = "opening", IsActive = true });
        await context.SaveChangesAsync();
    }

    private static async Task CompleteDailyAsync(PostgresTestDatabase db, HttpClient client, AuthResponse user)
    {
        await PostAsync(client, user, "session/start");
        int sessionId;
        await using (var context = db.CreateContext())
            sessionId = await context.PuzzleGameSessions.Where(x => x.UserId == user.UserId).Select(x => x.Id).SingleAsync();
        await PostAsync(client, user, "move", new { sessionId, uci = "e7e5", expectedMoveIndex = 1 });
    }

    private static async Task<HttpResponseMessage> SendAsync(HttpClient client, AuthResponse user, HttpMethod method, string path, object? body = null)
    {
        using var request = new HttpRequestMessage(method, path);
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", user.AccessToken);
        if (body != null) request.Content = JsonContent.Create(body);
        return await client.SendAsync(request);
    }

    private static async Task PostAsync(HttpClient client, AuthResponse user, string path, object? body = null)
    {
        using var response = await SendAsync(client, user, HttpMethod.Post, $"/api/puzzle/{path}", body);
        Assert.True(response.StatusCode == HttpStatusCode.OK, $"{path}: {response.StatusCode}: {await response.Content.ReadAsStringAsync()}");
    }

    private static async Task<JsonElement> GetAsync(HttpClient client, AuthResponse user, string path)
    {
        using var response = await SendAsync(client, user, HttpMethod.Get, path);
        var body = await response.Content.ReadAsStringAsync();
        Assert.True(response.StatusCode == HttpStatusCode.OK, $"{path}: {response.StatusCode}: {body}");
        using var json = JsonDocument.Parse(body);
        return json.RootElement.GetProperty("data").Clone();
    }
}
