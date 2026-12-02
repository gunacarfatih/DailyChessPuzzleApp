
using DailyChessPuzzleApi.Models;

using Microsoft.EntityFrameworkCore;

using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class ProfileHistoryIndexMigrationTests
{
    private const string PreviousMigration =
        "20261130094234_EnforceProfileDataIntegrity";

    private const string IndexMigration =
        "20261130103644_OptimizeProfileHistoryIndex";

    private const string IndexName =
        "IX_PuzzleAttempts_UserId_SubmittedAtUtc_Id";

    private static readonly DateTime Epoch =
        new(2024, 1, 1, 12, 0, 0, DateTimeKind.Utc);

    private static readonly DateOnly PlayedOn =
        DateOnly.FromDateTime(Epoch);

    // ---------------------------------------------------------
    // MIGRATION APPLICATION
    // ---------------------------------------------------------

    [PostgresFact]
    public async Task Migration_creates_profile_history_index()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync(
                PreviousMigration);

        Assert.False(
            await IndexExistsAsync(database));

        await database.MigrateAsync(IndexMigration);

        Assert.True(
            await IndexExistsAsync(database));

        await using var context = database.CreateContext();

        var applied =
            await context.Database.GetAppliedMigrationsAsync();

        Assert.Contains(PreviousMigration, applied);
        Assert.Contains(IndexMigration, applied);
    }

    // ---------------------------------------------------------
    // INDEX PROPERTIES
    // ---------------------------------------------------------

    [PostgresFact]
    public async Task Profile_history_index_is_valid_non_unique_btree()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync(
                IndexMigration);

        await using var context = database.CreateContext();

        var valid = await context.Database
            .SqlQueryRaw<bool>("""
                SELECT (
                    i.indisvalid
                    AND i.indisready
                    AND i.indislive
                    AND NOT i.indisunique
                    AND NOT i.indisprimary
                    AND am.amname = 'btree'
                    AND i.indnkeyatts = 3
                    AND i.indnatts = 3
                ) AS "Value"
                FROM pg_index AS i
                JOIN pg_class AS idx
                    ON idx.oid = i.indexrelid
                JOIN pg_class AS tbl
                    ON tbl.oid = i.indrelid
                JOIN pg_namespace AS n
                    ON n.oid = tbl.relnamespace
                JOIN pg_am AS am
                    ON am.oid = idx.relam
                WHERE n.nspname = current_schema()
                  AND tbl.relname = 'PuzzleAttempts'
                  AND idx.relname =
                    'IX_PuzzleAttempts_UserId_SubmittedAtUtc_Id'
                """)
            .SingleAsync();

        Assert.True(valid);
    }

    [PostgresFact]
    public async Task Profile_history_index_has_correct_column_order()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync(
                IndexMigration);

        await using var context = database.CreateContext();

        var columns = await context.Database
            .SqlQueryRaw<string>("""
                SELECT
                    a.attname::text ||
                    CASE
                        WHEN (i.indoption[k.position - 1] & 1) = 1
                            THEN ' DESC'
                        ELSE ' ASC'
                    END AS "Value"
                FROM pg_index AS i
                JOIN pg_class AS idx
                    ON idx.oid = i.indexrelid
                JOIN pg_class AS tbl
                    ON tbl.oid = i.indrelid
                JOIN pg_namespace AS n
                    ON n.oid = tbl.relnamespace
                CROSS JOIN LATERAL
                    generate_series(
                        1,
                        i.indnkeyatts::integer
                    ) AS k(position)
                JOIN pg_attribute AS a
                    ON a.attrelid = tbl.oid
                    AND a.attnum =
                        i.indkey[k.position - 1]
                WHERE n.nspname = current_schema()
                  AND tbl.relname = 'PuzzleAttempts'
                  AND idx.relname =
                    'IX_PuzzleAttempts_UserId_SubmittedAtUtc_Id'
                ORDER BY k.position
                """)
            .ToListAsync();

        Assert.Equal(
            new[]
            {
                "UserId ASC",
                "SubmittedAtUtc DESC",
                "Id DESC"
            },
            columns.ToArray());
    }

    [PostgresFact]
    public async Task Profile_history_index_excludes_guest_attempts()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync(
                IndexMigration);

        await using var context = database.CreateContext();

        var predicate = await context.Database
            .SqlQueryRaw<string>("""
                SELECT
                    pg_get_expr(
                        i.indpred,
                        i.indrelid
                    ) AS "Value"
                FROM pg_index AS i
                JOIN pg_class AS idx
                    ON idx.oid = i.indexrelid
                JOIN pg_class AS tbl
                    ON tbl.oid = i.indrelid
                JOIN pg_namespace AS n
                    ON n.oid = tbl.relnamespace
                WHERE n.nspname = current_schema()
                  AND tbl.relname = 'PuzzleAttempts'
                  AND idx.relname =
                    'IX_PuzzleAttempts_UserId_SubmittedAtUtc_Id'
                  AND i.indpred IS NOT NULL
                """)
            .SingleAsync();

        var normalized = predicate
            .Replace("(", "")
            .Replace(")", "")
            .Trim();

        Assert.Equal(
            "\"UserId\" IS NOT NULL",
            normalized);
    }

    // ---------------------------------------------------------
    // DATA PRESERVATION
    // ---------------------------------------------------------

    [PostgresFact]
    public async Task Up_migration_preserves_existing_profile_data()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync(
                PreviousMigration);

        await SeedAsync(database);

        var before = await ReadSnapshotAsync(database);

        var indexesBefore =
            await ReadExistingIndexesAsync(database);

        var constraintsBefore =
            await ReadConstraintsAsync(database);

        await database.MigrateAsync(IndexMigration);

        var after = await ReadSnapshotAsync(database);

        AssertSnapshotEqual(before, after);

        Assert.Equal(
            indexesBefore,
            await ReadExistingIndexesAsync(database));

        Assert.Equal(
            constraintsBefore,
            await ReadConstraintsAsync(database));

        Assert.True(
            await IndexExistsAsync(database));

        await using var context = database.CreateContext();

        Assert.Equal(
            2,
            await context.Users.CountAsync());

        Assert.Equal(
            4,
            await context.PuzzleAttempts.CountAsync());

        Assert.Equal(
            1,
            await context.PuzzleAttempts.CountAsync(
                x => x.UserId == null));

        Assert.Equal(
            2,
            await context.ProfileProgress.CountAsync());

        Assert.Equal(
            2,
            await context.UserAchievements.CountAsync());

        Assert.Equal(
            1,
            await context.UserStreaks.CountAsync());
    }

    // ---------------------------------------------------------
    // ROLLBACK
    // ---------------------------------------------------------

    [PostgresFact]
    public async Task Down_migration_removes_only_profile_history_index()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync(
                PreviousMigration);

        await SeedAsync(database);

        await database.MigrateAsync(IndexMigration);

        var before = await ReadSnapshotAsync(database);

        var indexesBefore =
            await ReadExistingIndexesAsync(database);

        var constraintsBefore =
            await ReadConstraintsAsync(database);

        Assert.True(
            await IndexExistsAsync(database));

        await database.MigrateAsync(PreviousMigration);

        Assert.False(
            await IndexExistsAsync(database));

        var after = await ReadSnapshotAsync(database);

        AssertSnapshotEqual(before, after);

        Assert.Equal(
            indexesBefore,
            await ReadExistingIndexesAsync(database));

        Assert.Equal(
            constraintsBefore,
            await ReadConstraintsAsync(database));

        await using var context = database.CreateContext();

        var applied =
            await context.Database.GetAppliedMigrationsAsync();

        Assert.Contains(PreviousMigration, applied);

        Assert.DoesNotContain(IndexMigration, applied);
    }

    [PostgresFact]
    public async Task Index_migration_supports_down_and_up_cycle()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync(
                PreviousMigration);

        await SeedAsync(database);

        var original =
            await ReadSnapshotAsync(database);

        var indexesBefore =
            await ReadExistingIndexesAsync(database);

        var constraintsBefore =
            await ReadConstraintsAsync(database);

        await database.MigrateAsync(IndexMigration);

        Assert.True(
            await IndexExistsAsync(database));

        await database.MigrateAsync(PreviousMigration);

        Assert.False(
            await IndexExistsAsync(database));

        await database.MigrateAsync(IndexMigration);

        Assert.True(
            await IndexExistsAsync(database));

        var final = await ReadSnapshotAsync(database);

        AssertSnapshotEqual(original, final);

        Assert.Equal(
            indexesBefore,
            await ReadExistingIndexesAsync(database));

        Assert.Equal(
            constraintsBefore,
            await ReadConstraintsAsync(database));

        await using var context = database.CreateContext();

        var applied =
            await context.Database.GetAppliedMigrationsAsync();

        Assert.Contains(PreviousMigration, applied);

        Assert.Single(
            applied, x => x == IndexMigration);
    }

    // ---------------------------------------------------------
    // MODEL AND SNAPSHOT
    // ---------------------------------------------------------

    [PostgresFact]
    public async Task Profile_history_index_matches_current_model_snapshot()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();

        Assert.False(
            context.Database.HasPendingModelChanges());

        Assert.Empty(
            await context.Database.GetPendingMigrationsAsync());

        Assert.True(
            await IndexExistsAsync(database));
    }

    // ---------------------------------------------------------
    // DATABASE CATALOG HELPERS
    // ---------------------------------------------------------

    private static async Task<bool> IndexExistsAsync(
        PostgresTestDatabase database)
    {
        await using var context = database.CreateContext();

        return await context.Database
            .SqlQuery<bool>($"""
                SELECT EXISTS (
                    SELECT 1
                    FROM pg_indexes
                    WHERE schemaname = current_schema()
                      AND tablename = 'PuzzleAttempts'
                      AND indexname = {IndexName}
                ) AS "Value"
                """)
            .SingleAsync();
    }

    private static async Task<string[]> ReadExistingIndexesAsync(
        PostgresTestDatabase database)
    {
        await using var context = database.CreateContext();

        return await context.Database
            .SqlQuery<string>($"""
                SELECT
                    tablename::text || ':' ||
                    indexname::text || ':' ||
                    indexdef AS "Value"
                FROM pg_indexes
                WHERE schemaname = current_schema()
                  AND indexname <> {IndexName}
                ORDER BY tablename, indexname
                """)
            .ToArrayAsync();
    }

    private static async Task<string[]> ReadConstraintsAsync(
        PostgresTestDatabase database)
    {
        await using var context = database.CreateContext();

        return await context.Database
            .SqlQueryRaw<string>("""
                SELECT
                    tbl.relname::text || ':' ||
                    c.conname::text || ':' ||
                    pg_get_constraintdef(c.oid) AS "Value"
                FROM pg_constraint AS c
                JOIN pg_class AS tbl
                    ON tbl.oid = c.conrelid
                JOIN pg_namespace AS n
                    ON n.oid = tbl.relnamespace
                WHERE n.nspname = current_schema()
                ORDER BY tbl.relname, c.conname
                """)
            .ToArrayAsync();
    }

    // ---------------------------------------------------------
    // SEED DATA
    // ---------------------------------------------------------

    private static async Task SeedAsync(
        PostgresTestDatabase database)
    {
        var ownerId = await AddUserAsync(database);

        var otherUserId = await AddUserAsync(database);

        var dailyAttemptId =
            await AddAttemptAsync(
                database,
                ownerId,
                Epoch);

        var bonusAttemptId =
            await AddAttemptAsync(
                database,
                ownerId,
                Epoch.AddMinutes(1));

        await AddAttemptAsync(
            database,
            otherUserId,
            Epoch);

        await AddAttemptAsync(
            database,
            null,
            Epoch);

        await using var context = database.CreateContext();

        context.ProfileProgress.AddRange(
            new ProfileProgress
            {
                UserId = ownerId,
                PuzzleAttemptId = dailyAttemptId,
                Kind = "daily",
                Xp = 175,
                DifficultyBonus = 25,
                WrongMoves = 0,
                UsedHint = false,
                PlayedOn = PlayedOn,
                CreatedAtUtc = Epoch
            },
            new ProfileProgress
            {
                UserId = ownerId,
                PuzzleAttemptId = bonusAttemptId,
                Kind = "bonus",
                Xp = 175,
                DifficultyBonus = 25,
                WrongMoves = 0,
                UsedHint = false,
                PlayedOn = PlayedOn,
                CreatedAtUtc = Epoch.AddMinutes(1)
            });

        context.UserAchievements.AddRange(
            new UserAchievement
            {
                UserId = ownerId,
                AchievementId = "first_solve",
                UnlockedAtUtc = Epoch
            },
            new UserAchievement
            {
                UserId = ownerId,
                AchievementId = "bonus_1",
                UnlockedAtUtc = Epoch.AddMinutes(1)
            });

        context.UserStreaks.Add(
            new UserStreak
            {
                UserId = ownerId,
                CurrentStreak = 1,
                BestStreak = 1,
                LastSolvedOn = PlayedOn,
                UpdatedAtUtc = Epoch
            });

        await context.SaveChangesAsync();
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
            FirstName = "Index",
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
        int? userId,
        DateTime submittedAtUtc)
    {
        await using var context = database.CreateContext();

        var puzzle = new Puzzle
        {
            LichessPuzzleId =
                Guid.NewGuid().ToString("N"),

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

            PlayedOn =
                DateOnly.FromDateTime(submittedAtUtc),

            SubmittedAtUtc = submittedAtUtc,
            Seconds = 10,
            WrongMoves = 0,
            UsedHint = false,
            Score = 500m
        };

        context.PuzzleAttempts.Add(attempt);

        await context.SaveChangesAsync();

        return attempt.Id;
    }

    // ---------------------------------------------------------
    // DATA SNAPSHOT HELPERS
    // ---------------------------------------------------------

    private static async Task<DatabaseSnapshot> ReadSnapshotAsync(
        PostgresTestDatabase database)
    {
        await using var context = database.CreateContext();

        var users = await context.Database
            .SqlQueryRaw<string>("""
                SELECT to_jsonb(t)::text AS "Value"
                FROM "Users" AS t
                ORDER BY t."Id"
                """)
            .ToArrayAsync();

        var puzzles = await context.Database
            .SqlQueryRaw<string>("""
                SELECT to_jsonb(t)::text AS "Value"
                FROM "Puzzles" AS t
                ORDER BY t."Id"
                """)
            .ToArrayAsync();

        var attempts = await context.Database
            .SqlQueryRaw<string>("""
                SELECT to_jsonb(t)::text AS "Value"
                FROM "PuzzleAttempts" AS t
                ORDER BY t."Id"
                """)
            .ToArrayAsync();

        var progress = await context.Database
            .SqlQueryRaw<string>("""
                SELECT to_jsonb(t)::text AS "Value"
                FROM "ProfileProgress" AS t
                ORDER BY t."Id"
                """)
            .ToArrayAsync();

        var achievements = await context.Database
            .SqlQueryRaw<string>("""
                SELECT to_jsonb(t)::text AS "Value"
                FROM "UserAchievements" AS t
                ORDER BY t."Id"
                """)
            .ToArrayAsync();

        var streaks = await context.Database
            .SqlQueryRaw<string>("""
                SELECT to_jsonb(t)::text AS "Value"
                FROM "UserStreaks" AS t
                ORDER BY t."UserId"
                """)
            .ToArrayAsync();

        return new DatabaseSnapshot(
            users,
            puzzles,
            attempts,
            progress,
            achievements,
            streaks);
    }

    private static void AssertSnapshotEqual(
        DatabaseSnapshot expected,
        DatabaseSnapshot actual)
    {
        Assert.Equal(expected.Users, actual.Users);

        Assert.Equal(expected.Puzzles, actual.Puzzles);

        Assert.Equal(expected.Attempts, actual.Attempts);

        Assert.Equal(expected.Progress, actual.Progress);

        Assert.Equal(
            expected.Achievements,
            actual.Achievements);

        Assert.Equal(expected.Streaks, actual.Streaks);
    }

    private sealed record DatabaseSnapshot(
        string[] Users,
        string[] Puzzles,
        string[] Attempts,
        string[] Progress,
        string[] Achievements,
        string[] Streaks);
}
