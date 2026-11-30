using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Npgsql;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class ProfileAchievementMigrationTests
{
    private const string BeforeProfile = "20261127080216_ScoringSessionTiming";
    private const string Profile = "20261127121557_AddProfileProgress";
    private const string Achievements = "20261130071007_AddUserAchievements";
    private const string Streaks = "20261130075738_AddUserStreaks";
    private static readonly DateTime Epoch = new(2024, 1, 1, 12, 0, 0, DateTimeKind.Utc);

    [PostgresFact]
    public async Task Empty_database_migrates_successfully()
    {
        await using var db = await PostgresTestDatabase.CreateMigratedAsync(Achievements);
        await using var context = db.CreateContext();
        Assert.Contains(Achievements, await context.Database.GetAppliedMigrationsAsync());
        Assert.Empty(await context.ProfileProgress.ToListAsync());
        Assert.Empty(await context.UserAchievements.ToListAsync());
        await using var connection = new NpgsqlConnection(db.ConnectionString);
        await connection.OpenAsync();
        await using var command = new NpgsqlCommand("SELECT table_schema FROM information_schema.tables WHERE table_name = '__EFMigrationsHistory' AND table_schema = current_schema()", connection);
        Assert.Equal(new NpgsqlConnectionStringBuilder(db.ConnectionString).SearchPath, (string?)await command.ExecuteScalarAsync());
    }

    [PostgresFact]
    public async Task Historical_attempts_backfill_xp_and_exclude_guests()
    {
        await using var db = await PostgresTestDatabase.CreateMigratedAsync(BeforeProfile);
        var user = await AddUser(db, "boundaries");
        var ids = new List<int>();
        ids.Add(await AddAttempt(db, user, 1000, 0, 0));
        ids.Add(await AddAttempt(db, user, 1001, 1, 1));
        ids.Add(await AddAttempt(db, user, 2000, 2, 2, wrong: 1));
        ids.Add(await AddAttempt(db, user, 2001, 3, 3, hint: true));
        ids.Add(await AddAttempt(db, user, 2001, 3, 4, bonus: true));
        await AddAttempt(db, null, 2001, 4, 5);
        await db.MigrateAsync(Profile);
        await using (var context = db.CreateContext())
        {
            var rows = await context.ProfileProgress.OrderBy(x => x.CreatedAtUtc).ToListAsync();
            Assert.Equal(ids.ToArray(), rows.Select(x => x.PuzzleAttemptId).ToArray());
            Assert.Equal(new[] { 150, 175, 150, 175, 200 }, rows.Select(x => x.Xp).ToArray());
            Assert.Equal(new[] { 0, 25, 25, 50, 50 }, rows.Select(x => x.DifficultyBonus).ToArray());
            Assert.Equal(new[] { "daily", "daily", "daily", "daily", "bonus" }, rows.Select(x => x.Kind).ToArray());
            Assert.All(rows, x => Assert.Equal(user, x.UserId));
            Assert.Equal(1, rows[2].WrongMoves);
            Assert.True(rows[3].UsedHint);
            Assert.Equal(Epoch.AddDays(4), rows[4].CreatedAtUtc);
        }
        await db.MigrateAsync(Achievements);
        await using var verification = db.CreateContext();
        var unlocked = await verification.UserAchievements.ToDictionaryAsync(x => x.AchievementId, x => x.UnlockedAtUtc);
        Assert.Equal(Epoch, unlocked["first_solve"]);
        Assert.Equal(Epoch, unlocked["perfect_1"]);
        Assert.Equal(Epoch.AddDays(3), unlocked["hard_1"]);
        Assert.Equal(Epoch.AddDays(4), unlocked["bonus_1"]);
        Assert.Equal(Epoch.AddDays(3), unlocked["xp_500"]);
        Assert.Equal(Epoch.AddDays(2), unlocked["streak_3"]);
        Assert.Equal(6, unlocked.Count);
    }

    [PostgresFact]
    public async Task Out_of_order_daily_dates_unlock_streak_only_when_gap_is_filled()
    {
        await using var db = await PostgresTestDatabase.CreateMigratedAsync(BeforeProfile);
        var user = await AddUser(db, "streak");
        var other = await AddUser(db, "other");
        await AddAttempt(db, user, 1000, 0, 0);
        await AddAttempt(db, user, 1000, 2, 2);
        await AddAttempt(db, user, 1000, 3, 3);
        await AddAttempt(db, user, 1000, 1, 4);
        await AddAttempt(db, other, 1000, 1, 1);
        await db.MigrateAsync(Achievements);
        await using var context = db.CreateContext();
        var rows = await context.UserAchievements.ToListAsync();
        Assert.Equal(Epoch.AddDays(4), Assert.Single(rows.Where(x => x.UserId == user && x.AchievementId == "streak_3")).UnlockedAtUtc);
        Assert.Equal(2, rows.Count(x => x.UserId == other));
        Assert.DoesNotContain(rows, x => x.UserId == other && x.AchievementId == "streak_3");
    }

    [PostgresFact]
    public async Task All_thirty_achievements_are_backfilled_with_first_unlock_dates()
    {
        await using var db = await PostgresTestDatabase.CreateMigratedAsync(BeforeProfile);
        var user = await AddUser(db, "catalog");
        // 950 daily + 50 bonus, all hard and perfect. Bulk seed historical rows.
        await using (var connection = new NpgsqlConnection(db.ConnectionString))
        {
            await connection.OpenAsync();
            await using var command = new NpgsqlCommand("""
                INSERT INTO "Puzzles" ("LichessPuzzleId", "Fen", "Moves", "Rating", "Popularity", "Themes", "IsActive")
                SELECT 'catalog-' || n, 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1', 'e2e4 e7e5', 2001, 100, 'opening', TRUE
                FROM generate_series(0,999) n;
                INSERT INTO "PuzzleAttempts" ("PuzzleId", "UserId", "Seconds", "WrongMoves", "UsedHint", "Score", "PlayedOn", "SubmittedAtUtc")
                SELECT p."Id", @user, 10, 0, FALSE, 500, DATE '2024-01-01' + CASE WHEN n < 950 THEN n ELSE n-950 END,
                       TIMESTAMPTZ '2024-01-01 12:00:00+00' + n * INTERVAL '1 day'
                FROM generate_series(0,999) n JOIN "Puzzles" p ON p."LichessPuzzleId" = 'catalog-' || n;
                INSERT INTO "BonusPuzzleAssignments" ("UserId", "PuzzleId", "PuzzleDate", "StartedAtUtc", "CompletedAtUtc", "IsCompleted", "PuzzleAttemptId", "CreatedAtUtc")
                SELECT a."UserId", a."PuzzleId", a."PlayedOn", a."SubmittedAtUtc" - INTERVAL '10 seconds', a."SubmittedAtUtc", TRUE, a."Id", a."SubmittedAtUtc"
                FROM "PuzzleAttempts" a JOIN "Puzzles" p ON p."Id" = a."PuzzleId"
                WHERE a."UserId" = @user AND p."LichessPuzzleId" IN (SELECT 'catalog-' || n FROM generate_series(950,999) n);
                """, connection);
            command.Parameters.AddWithValue("user", user);
            await command.ExecuteNonQueryAsync();
        }
        await db.MigrateAsync(Achievements);
        await using var context = db.CreateContext();
        var actual = await context.UserAchievements.Where(x => x.UserId == user).ToDictionaryAsync(x => x.AchievementId, x => x.UnlockedAtUtc);
        var expected = new Dictionary<string, int>
        {
            ["first_solve"] = 0,
            ["daily_10"] = 9,
            ["daily_50"] = 49,
            ["daily_100"] = 99,
            ["daily_365"] = 364,
            ["streak_3"] = 2,
            ["streak_7"] = 6,
            ["streak_14"] = 13,
            ["streak_30"] = 29,
            ["streak_60"] = 59,
            ["streak_100"] = 99,
            ["bonus_1"] = 950,
            ["bonus_10"] = 959,
            ["bonus_50"] = 999,
            ["perfect_1"] = 0,
            ["perfect_10"] = 9,
            ["perfect_50"] = 49,
            ["solves_25"] = 24,
            ["solves_250"] = 249,
            ["solves_1000"] = 999,
            ["xp_500"] = 2,
            ["xp_2500"] = 11,
            ["xp_10000"] = 46,
            ["xp_50000"] = 246,
            ["hard_1"] = 0,
            ["hard_10"] = 9,
            ["hard_50"] = 49,
            ["no_hint_25"] = 24,
            ["no_wrong_25"] = 24,
            ["mixed_10"] = 959
        };
        Assert.Equal(30, actual.Count);
        foreach (var pair in expected)
            Assert.Equal(Epoch.AddDays(pair.Value), actual[pair.Key]);
        Assert.Equal(1000, await context.ProfileProgress.CountAsync());
        await db.MigrateAsync(Achievements);
        var repeated = await context.UserAchievements.AsNoTracking().ToDictionaryAsync(x => x.AchievementId, x => x.UnlockedAtUtc);
        Assert.Equal(actual.Count, repeated.Count);
        foreach (var pair in actual) Assert.Equal(pair.Value, repeated[pair.Key]);
    }

    [PostgresFact]
    public async Task Seven_day_milestone_contributes_to_xp_achievement()
    {
        await using var db = await PostgresTestDatabase.CreateMigratedAsync(BeforeProfile);
        var user = await AddUser(db, "milestone");
        // 12 perfect hard solves = 2400 base XP; the seven-day reward reaches 2500.
        for (var i = 0; i < 12; i++) await AddAttempt(db, user, 2001, i, i);
        await db.MigrateAsync(Achievements);
        await using var context = db.CreateContext();
        var achievement = await context.UserAchievements.SingleAsync(x => x.UserId == user && x.AchievementId == "xp_2500");
        Assert.Equal(Epoch.AddDays(11), achievement.UnlockedAtUtc);
        Assert.Equal(2400, await context.ProfileProgress.SumAsync(x => x.Xp));
    }

    [PostgresFact]
    public async Task Streak_migration_backfills_first_rewards_and_latest_run()
    {
        await using var db = await PostgresTestDatabase.CreateMigratedAsync(BeforeProfile);
        var user = await AddUser(db, "streak-rewards");
        var other = await AddUser(db, "bonus-only");
        for (var i = 0; i < 30; i++)
            await AddAttempt(db, user, 1000, i, i);
        for (var i = 40; i < 47; i++)
            await AddAttempt(db, user, 1000, i, i);
        await AddAttempt(db, other, 1000, 0, 0, bonus: true);
        await AddAttempt(db, null, 1000, 0, 0);
        await db.MigrateAsync(Achievements);
        await db.MigrateAsync(Streaks);
        await using var context = db.CreateContext();
        var streak = await context.UserStreaks.AsNoTracking().SingleAsync();
        Assert.Equal(user, streak.UserId);
        Assert.Equal(7, streak.CurrentStreak);
        Assert.Equal(30, streak.BestStreak);
        Assert.Equal(DateOnly.FromDateTime(Epoch.AddDays(46)), streak.LastSolvedOn);
        Assert.Equal(Epoch.AddDays(6), streak.SevenDayRewardedAtUtc);
        Assert.Equal(Epoch.AddDays(29), streak.ThirtyDayRewardedAtUtc);
        await db.MigrateAsync(Streaks);
        var repeated = await context.UserStreaks.AsNoTracking().SingleAsync();
        Assert.Equal(streak.SevenDayRewardedAtUtc, repeated.SevenDayRewardedAtUtc);
        Assert.Equal(streak.ThirtyDayRewardedAtUtc, repeated.ThirtyDayRewardedAtUtc);
    }

    private static async Task<int> AddUser(PostgresTestDatabase db, string name)
    {
        await using var context = db.CreateContext();
        var user = new User { Username = name, Email = name + "@example.test", FirstName = "Test", LastName = "User", EmailVerified = true, CreatedAtUtc = Epoch };
        context.Users.Add(user);
        await context.SaveChangesAsync();
        return user.Id;
    }

    private static async Task<int> AddAttempt(PostgresTestDatabase db, int? user, int rating, int playedDay, int eventDay, int wrong = 0, bool hint = false, bool bonus = false)
    {
        await using var context = db.CreateContext();
        var puzzle = new Puzzle { LichessPuzzleId = Guid.NewGuid().ToString("N"), Fen = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", Moves = "e2e4 e7e5", Rating = rating, Popularity = 100, Themes = "opening", IsActive = true };
        context.Puzzles.Add(puzzle);
        await context.SaveChangesAsync();
        var attempt = new PuzzleAttempt { PuzzleId = puzzle.Id, UserId = user, ClientId = user is null ? "migration-guest" : null, PlayedOn = DateOnly.FromDateTime(Epoch.AddDays(playedDay)), SubmittedAtUtc = Epoch.AddDays(eventDay), Seconds = 10, WrongMoves = wrong, UsedHint = hint, Score = 500m };
        context.PuzzleAttempts.Add(attempt);
        await context.SaveChangesAsync();
        if (bonus)
        {
            context.BonusPuzzleAssignments.Add(new BonusPuzzleAssignment { UserId = user!.Value, PuzzleId = puzzle.Id, PuzzleDate = attempt.PlayedOn, PuzzleAttemptId = attempt.Id, IsCompleted = true, StartedAtUtc = attempt.SubmittedAtUtc.AddSeconds(-10), CompletedAtUtc = attempt.SubmittedAtUtc, CreatedAtUtc = attempt.SubmittedAtUtc });
            await context.SaveChangesAsync();
        }
        return attempt.Id;
    }
}
