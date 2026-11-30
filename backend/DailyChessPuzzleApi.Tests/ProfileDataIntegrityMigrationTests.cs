using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Npgsql;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class ProfileDataIntegrityMigrationTests
{
    private const string PreviousMigration =
        "20261130075738_AddUserStreaks";

    private const string IntegrityMigration =
        "20261130094234_EnforceProfileDataIntegrity";

    private static readonly DateTime Epoch =
        new(2024, 1, 1, 12, 0, 0, DateTimeKind.Utc);

    private static readonly DateOnly PlayedOn =
        DateOnly.FromDateTime(Epoch);

    [PostgresFact]
    public async Task Migration_preserves_valid_historical_data()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync(
                PreviousMigration);

        var seed = await SeedAsync(database);

        var before = await ReadSnapshotAsync(database);

        await database.MigrateAsync(IntegrityMigration);

        var after = await ReadSnapshotAsync(database);

        Assert.Equal(before.Progress, after.Progress);
        Assert.Equal(before.Achievements, after.Achievements);
        Assert.Equal(before.Attempts, after.Attempts);
        Assert.Equal(before.Streaks, after.Streaks);

        await using var context = database.CreateContext();

        var applied =
            await context.Database.GetAppliedMigrationsAsync();

        Assert.Contains(IntegrityMigration, applied);

        Assert.True(
            await context.Users.AnyAsync(
                x => x.Id == seed.UserId));

        Assert.Equal(2, await context.ProfileProgress.CountAsync());
        Assert.Equal(2, await context.UserAchievements.CountAsync());
        Assert.Equal(3, await context.PuzzleAttempts.CountAsync());
        Assert.Equal(1, await context.UserStreaks.CountAsync());
    }

    [PostgresFact]
    public async Task Migration_rejects_invalid_progress_kind()
    {
        await AssertInvalidHistoryRejectedAsync(
            async (database, seed) =>
            {
                await using var context =
                    database.CreateContext();

                await context.Database.ExecuteSqlAsync($"""
                    UPDATE "ProfileProgress"
                    SET "Kind" = 'invalid'
                    WHERE "Id" = {seed.ProgressId}
                    """);
            },
            "invalid profile progress records");
    }

    [PostgresFact]
    public async Task Migration_rejects_non_positive_xp()
    {
        await AssertInvalidHistoryRejectedAsync(
            async (database, seed) =>
            {
                await using var context =
                    database.CreateContext();

                await context.Database.ExecuteSqlAsync($"""
                    UPDATE "ProfileProgress"
                    SET "Xp" = 0
                    WHERE "Id" = {seed.ProgressId}
                    """);
            },
            "invalid profile progress records");
    }

    [PostgresFact]
    public async Task Migration_rejects_invalid_difficulty_bonus()
    {
        await AssertInvalidHistoryRejectedAsync(
            async (database, seed) =>
            {
                await using var context =
                    database.CreateContext();

                await context.Database.ExecuteSqlAsync($"""
                    UPDATE "ProfileProgress"
                    SET "DifficultyBonus" = 99
                    WHERE "Id" = {seed.ProgressId}
                    """);
            },
            "invalid profile progress records");
    }

    [PostgresFact]
    public async Task Migration_rejects_negative_wrong_moves()
    {
        await AssertInvalidHistoryRejectedAsync(
            async (database, seed) =>
            {
                await using var context =
                    database.CreateContext();

                await context.Database.ExecuteSqlAsync($"""
                    UPDATE "ProfileProgress"
                    SET "WrongMoves" = -1
                    WHERE "Id" = {seed.ProgressId}
                    """);
            },
            "invalid profile progress records");
    }

    [PostgresFact]
    public async Task Migration_rejects_duplicate_daily_progress()
    {
        await AssertInvalidHistoryRejectedAsync(
            async (database, seed) =>
            {
                await using var context =
                    database.CreateContext();

                var attemptId =
                    await AddAttemptAsync(
                        database,
                        seed.UserId);

                context.ProfileProgress.Add(
                    CreateProgress(
                        seed.UserId,
                        attemptId,
                        "daily"));

                await context.SaveChangesAsync();
            },
            "duplicate daily or bonus XP records");
    }

    [PostgresFact]
    public async Task Migration_rejects_duplicate_bonus_progress()
    {
        await AssertInvalidHistoryRejectedAsync(
            async (database, seed) =>
            {
                await using var context =
                    database.CreateContext();

                var attemptId =
                    await AddAttemptAsync(
                        database,
                        seed.UserId);

                context.ProfileProgress.Add(
                    CreateProgress(
                        seed.UserId,
                        attemptId,
                        "bonus"));

                await context.SaveChangesAsync();
            },
            "duplicate daily or bonus XP records");
    }

    [PostgresFact]
    public async Task Migration_rejects_mismatched_attempt_owner()
    {
        await AssertInvalidHistoryRejectedAsync(
            async (database, seed) =>
            {
                await using var context =
                    database.CreateContext();

                var otherUserId =
                    await AddUserAsync(database);

                await context.Database.ExecuteSqlAsync($"""
                    UPDATE "ProfileProgress"
                    SET "UserId" = {otherUserId}
                    WHERE "Id" = {seed.ProgressId}
                    """);
            },
            "invalid puzzle attempt ownership");
    }

    [PostgresFact]
    public async Task Migration_rejects_progress_for_guest_attempt()
    {
        await AssertInvalidHistoryRejectedAsync(
            async (database, seed) =>
            {
                await using var context =
                    database.CreateContext();

                await context.Database.ExecuteSqlAsync($"""
                    UPDATE "ProfileProgress"
                    SET "PuzzleAttemptId" = {seed.GuestAttemptId}
                    WHERE "Id" = {seed.ProgressId}
                    """);
            },
            "invalid puzzle attempt ownership");
    }

    [PostgresFact]
    public async Task Migration_rejects_invalid_achievement_identifier()
    {
        await AssertInvalidHistoryRejectedAsync(
            async (database, seed) =>
            {
                await using var context =
                    database.CreateContext();

                await context.Database.ExecuteSqlAsync($"""
                    UPDATE "UserAchievements"
                    SET "AchievementId" = 'INVALID-ID'
                    WHERE "UserId" = {seed.UserId}
                      AND "AchievementId" = 'first_solve'
                    """);
            },
            "invalid achievement identifiers");
    }

    [PostgresFact]
    public async Task Failed_migration_can_be_retried_after_data_correction()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync(
                PreviousMigration);

        var seed = await SeedAsync(database);

        await using (var context = database.CreateContext())
        {
            await context.Database.ExecuteSqlAsync($"""
                UPDATE "ProfileProgress"
                SET "Xp" = -100
                WHERE "Id" = {seed.ProgressId}
                """);
        }

        var exception =
            await Assert.ThrowsAsync<PostgresException>(
                () => database.MigrateAsync(IntegrityMigration));

        Assert.Equal(
            PostgresErrorCodes.RaiseException,
            exception.SqlState);

        await AssertIntegrityMigrationNotAppliedAsync(database);

        await using (var context = database.CreateContext())
        {
            await context.Database.ExecuteSqlAsync($"""
                UPDATE "ProfileProgress"
                SET "Xp" = 175
                WHERE "Id" = {seed.ProgressId}
                """);
        }

        var before = await ReadSnapshotAsync(database);

        await database.MigrateAsync(IntegrityMigration);

        var after = await ReadSnapshotAsync(database);

        Assert.Equal(before.Progress, after.Progress);
        Assert.Equal(before.Achievements, after.Achievements);
        Assert.Equal(before.Attempts, after.Attempts);
        Assert.Equal(before.Streaks, after.Streaks);

        await using var verification =
            database.CreateContext();

        var applied =
            await verification.Database.GetAppliedMigrationsAsync();

        Assert.Contains(IntegrityMigration, applied);
    }

    [PostgresFact]
    public async Task Down_migration_preserves_data_and_removes_constraints()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync(
                PreviousMigration);

        var seed = await SeedAsync(database);

        await database.MigrateAsync(IntegrityMigration);

        var before = await ReadSnapshotAsync(database);

        await database.MigrateAsync(PreviousMigration);

        var after = await ReadSnapshotAsync(database);

        Assert.Equal(before.Progress, after.Progress);
        Assert.Equal(before.Achievements, after.Achievements);
        Assert.Equal(before.Attempts, after.Attempts);
        Assert.Equal(before.Streaks, after.Streaks);

        await AssertIntegrityMigrationNotAppliedAsync(database);

        // The previous schema must allow values rejected
        // by the new profile integrity migration.
        await using (var context = database.CreateContext())
        {
            await context.Database.ExecuteSqlAsync($"""
                UPDATE "ProfileProgress"
                SET "Xp" = 0
                WHERE "Id" = {seed.ProgressId}
                """);
        }

        await using var verification =
            database.CreateContext();

        var progress =
            await verification.ProfileProgress.SingleAsync(
                x => x.Id == seed.ProgressId);

        Assert.Equal(0, progress.Xp);
    }

    [PostgresFact]
    public async Task Integrity_migration_supports_down_and_up_cycle()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync(
                PreviousMigration);

        var seed = await SeedAsync(database);

        var original = await ReadSnapshotAsync(database);

        await database.MigrateAsync(IntegrityMigration);

        await database.MigrateAsync(PreviousMigration);

        await AssertIntegrityMigrationNotAppliedAsync(database);

        await database.MigrateAsync(IntegrityMigration);

        var final = await ReadSnapshotAsync(database);

        Assert.Equal(original.Progress, final.Progress);
        Assert.Equal(original.Achievements, final.Achievements);
        Assert.Equal(original.Attempts, final.Attempts);
        Assert.Equal(original.Streaks, final.Streaks);

        await using var context = database.CreateContext();

        var applied =
            await context.Database.GetAppliedMigrationsAsync();

        Assert.Contains(IntegrityMigration, applied);

        var exception =
            await Assert.ThrowsAsync<PostgresException>(
                () => context.Database.ExecuteSqlAsync($"""
                    UPDATE "ProfileProgress"
                    SET "Xp" = 0
                    WHERE "Id" = {seed.ProgressId}
                    """));

        Assert.Equal(
            PostgresErrorCodes.CheckViolation,
            exception.SqlState);

        Assert.Equal(
            "CK_ProfileProgress_Xp",
            exception.ConstraintName);
    }

    private static async Task AssertInvalidHistoryRejectedAsync(
        Func<PostgresTestDatabase, SeedData, Task> corrupt,
        string expectedMessage)
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync(
                PreviousMigration);

        var seed = await SeedAsync(database);

        await corrupt(database, seed);

        var before = await ReadSnapshotAsync(database);

        var exception =
            await Assert.ThrowsAsync<PostgresException>(
                () => database.MigrateAsync(IntegrityMigration));

        Assert.Equal(
            PostgresErrorCodes.RaiseException,
            exception.SqlState);

        Assert.Contains(
            expectedMessage,
            exception.MessageText);

        await AssertIntegrityMigrationNotAppliedAsync(database);

        var after = await ReadSnapshotAsync(database);

        // A failed migration must not modify or delete data.
        Assert.Equal(before.Progress, after.Progress);
        Assert.Equal(before.Achievements, after.Achievements);
        Assert.Equal(before.Attempts, after.Attempts);
        Assert.Equal(before.Streaks, after.Streaks);
    }

    private static async Task AssertIntegrityMigrationNotAppliedAsync(
        PostgresTestDatabase database)
    {
        await using var context = database.CreateContext();

        var applied =
            (await context.Database.GetAppliedMigrationsAsync())
            .ToArray();

        Assert.Contains(PreviousMigration, applied);
        Assert.DoesNotContain(IntegrityMigration, applied);

        // Verify that the failed or reverted migration
        // has not left any of its new constraints behind.
        var constraints =
            await context.Database.SqlQueryRaw<string>("""
                SELECT c.conname::text AS "Value"
                FROM pg_constraint AS c
                JOIN pg_namespace AS n
                    ON n.oid = c.connamespace
                WHERE n.nspname = current_schema()
                  AND c.conname IN (
                    'CK_ProfileProgress_Kind',
                    'CK_ProfileProgress_Xp',
                    'CK_ProfileProgress_DifficultyBonus',
                    'CK_ProfileProgress_WrongMoves',
                    'CK_UserAchievements_AchievementId',
                    'UQ_PuzzleAttempts_Id_UserId',
                    'FK_ProfileProgress_AttemptOwner'
                  )
                """).ToListAsync();

        Assert.Empty(constraints);

        // The original index must still exist,
        // but it must not be unique.
        var indexUnique =
            await context.Database.SqlQueryRaw<bool>("""
                SELECT i.indisunique AS "Value"
                FROM pg_index AS i
                JOIN pg_class AS c
                    ON c.oid = i.indexrelid
                JOIN pg_namespace AS n
                    ON n.oid = c.relnamespace
                WHERE n.nspname = current_schema()
                  AND c.relname =
                    'IX_ProfileProgress_UserId_PlayedOn_Kind'
                """).SingleAsync();

        Assert.False(indexUnique);
    }

    private static async Task<SeedData> SeedAsync(
        PostgresTestDatabase database)
    {
        var userId = await AddUserAsync(database);

        var dailyAttemptId =
            await AddAttemptAsync(database, userId);

        var bonusAttemptId =
            await AddAttemptAsync(database, userId);

        var guestAttemptId =
            await AddAttemptAsync(database, null);

        await using var context = database.CreateContext();

        var daily =
            CreateProgress(userId, dailyAttemptId, "daily");

        var bonus =
            CreateProgress(userId, bonusAttemptId, "bonus");

        context.ProfileProgress.AddRange(daily, bonus);

        context.UserAchievements.AddRange(
            new UserAchievement
            {
                UserId = userId,
                AchievementId = "first_solve",
                UnlockedAtUtc = Epoch
            },
            new UserAchievement
            {
                UserId = userId,
                AchievementId = "bonus_1",
                UnlockedAtUtc = Epoch.AddMinutes(1)
            });

        context.UserStreaks.Add(
            new UserStreak
            {
                UserId = userId,
                CurrentStreak = 1,
                BestStreak = 1,
                LastSolvedOn = PlayedOn,
                UpdatedAtUtc = Epoch
            });

        await context.SaveChangesAsync();

        return new SeedData(
            userId,
            daily.Id,
            guestAttemptId);
    }

    private static ProfileProgress CreateProgress(
        int userId,
        int attemptId,
        string kind)
    {
        return new ProfileProgress
        {
            UserId = userId,
            PuzzleAttemptId = attemptId,
            Kind = kind,
            Xp = 175,
            DifficultyBonus = 25,
            WrongMoves = 0,
            UsedHint = false,
            PlayedOn = PlayedOn,
            CreatedAtUtc = Epoch
        };
    }

    private static async Task<int> AddUserAsync(
        PostgresTestDatabase database)
    {
        await using var context = database.CreateContext();

        var name = $"test-{Guid.NewGuid():N}"[..24];

        var user = new User
        {
            Username = name,
            Email = $"{name}@example.test",
            FirstName = "Migration",
            LastName = "Test",
            EmailVerified = true,
            CreatedAtUtc = Epoch
        };

        context.Users.Add(user);

        await context.SaveChangesAsync();

        return user.Id;
    }

    private static async Task<int> AddAttemptAsync(
        PostgresTestDatabase database,
        int? userId)
    {
        await using var context = database.CreateContext();

        var puzzle = new Puzzle
        {
            LichessPuzzleId = Guid.NewGuid().ToString("N"),
            Fen =
                "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
            Moves = "e2e4 e7e5",
            Rating = 1200,
            Popularity = 100,
            Themes = "opening",
            IsActive = true
        };

        context.Puzzles.Add(puzzle);

        await context.SaveChangesAsync();

        var attempt = new PuzzleAttempt
        {
            PuzzleId = puzzle.Id,
            UserId = userId,
            ClientId = userId is null
                ? $"guest-{Guid.NewGuid():N}"
                : null,
            PlayedOn = PlayedOn,
            SubmittedAtUtc = Epoch,
            Seconds = 10,
            WrongMoves = 0,
            UsedHint = false,
            Score = 500m
        };

        context.PuzzleAttempts.Add(attempt);

        await context.SaveChangesAsync();

        return attempt.Id;
    }

    private static async Task<DatabaseSnapshot> ReadSnapshotAsync(
        PostgresTestDatabase database)
    {
        await using var context = database.CreateContext();

        var progress =
            await context.ProfileProgress
                .AsNoTracking()
                .OrderBy(x => x.Id)
                .Select(x => new ProgressSnapshot(
                    x.Id,
                    x.UserId,
                    x.PuzzleAttemptId,
                    x.Kind,
                    x.Xp,
                    x.DifficultyBonus,
                    x.WrongMoves,
                    x.UsedHint,
                    x.PlayedOn,
                    x.CreatedAtUtc))
                .ToArrayAsync();

        var achievements =
            await context.UserAchievements
                .AsNoTracking()
                .OrderBy(x => x.Id)
                .Select(x => new AchievementSnapshot(
                    x.Id,
                    x.UserId,
                    x.AchievementId,
                    x.UnlockedAtUtc))
                .ToArrayAsync();

        var attempts =
            await context.PuzzleAttempts
                .AsNoTracking()
                .OrderBy(x => x.Id)
                .Select(x => new AttemptSnapshot(
                    x.Id,
                    x.UserId,
                    x.PuzzleId,
                    x.ClientId,
                    x.PlayedOn,
                    x.SubmittedAtUtc,
                    x.Score))
                .ToArrayAsync();

        var streaks =
            await context.UserStreaks
                .AsNoTracking()
                .OrderBy(x => x.UserId)
                .Select(x => new StreakSnapshot(
                    x.UserId,
                    x.CurrentStreak,
                    x.BestStreak,
                    x.LastSolvedOn,
                    x.SevenDayRewardedAtUtc,
                    x.ThirtyDayRewardedAtUtc,
                    x.UpdatedAtUtc))
                .ToArrayAsync();

        return new DatabaseSnapshot(
            progress,
            achievements,
            attempts,
            streaks);
    }

    private sealed record SeedData(
        int UserId,
        long ProgressId,
        int GuestAttemptId);

    private sealed record ProgressSnapshot(
        long Id,
        int UserId,
        int PuzzleAttemptId,
        string Kind,
        int Xp,
        int DifficultyBonus,
        int WrongMoves,
        bool UsedHint,
        DateOnly PlayedOn,
        DateTime CreatedAtUtc);

    private sealed record AchievementSnapshot(
        long Id,
        int UserId,
        string AchievementId,
        DateTime UnlockedAtUtc);

    private sealed record AttemptSnapshot(
        int Id,
        int? UserId,
        int PuzzleId,
        string? ClientId,
        DateOnly PlayedOn,
        DateTime SubmittedAtUtc,
        decimal Score);

    private sealed record StreakSnapshot(
        int UserId,
        int CurrentStreak,
        int BestStreak,
        DateOnly? LastSolvedOn,
        DateTime? SevenDayRewardedAtUtc,
        DateTime? ThirtyDayRewardedAtUtc,
        DateTime UpdatedAtUtc);

    private sealed record DatabaseSnapshot(
        ProgressSnapshot[] Progress,
        AchievementSnapshot[] Achievements,
        AttemptSnapshot[] Attempts,
        StreakSnapshot[] Streaks);
}