using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Npgsql;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class ProfileDataIntegrityTests
{
    private static readonly DateTime Epoch =
        new(2024, 1, 1, 12, 0, 0, DateTimeKind.Utc);

    private static readonly DateOnly PlayedOn =
        DateOnly.FromDateTime(Epoch);

    [PostgresFact]
    public async Task Database_rejects_invalid_progress_kind()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await AddUserAsync(database);
        var attemptId = await AddAttemptAsync(database, userId);

        var progress = CreateProgress(userId, attemptId);
        progress.Kind = "invalid";

        await AssertProgressRejectedAsync(
            database,
            progress,
            PostgresErrorCodes.CheckViolation,
            "CK_ProfileProgress_Kind");
    }

    [PostgresFact]
    public async Task Database_rejects_non_positive_xp()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await AddUserAsync(database);
        var attemptId = await AddAttemptAsync(database, userId);

        foreach (var xp in new[] { 0, -1, -100 })
        {
            var progress = CreateProgress(userId, attemptId);
            progress.Xp = xp;

            await AssertProgressRejectedAsync(
                database,
                progress,
                PostgresErrorCodes.CheckViolation,
                "CK_ProfileProgress_Xp");
        }
    }

    [PostgresFact]
    public async Task Database_rejects_invalid_difficulty_bonus()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await AddUserAsync(database);
        var attemptId = await AddAttemptAsync(database, userId);

        foreach (var bonus in new[] { -25, 1, 24, 26, 49, 51, 100 })
        {
            var progress = CreateProgress(userId, attemptId);
            progress.DifficultyBonus = bonus;

            await AssertProgressRejectedAsync(
                database,
                progress,
                PostgresErrorCodes.CheckViolation,
                "CK_ProfileProgress_DifficultyBonus");
        }
    }

    [PostgresFact]
    public async Task Database_rejects_negative_wrong_moves()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await AddUserAsync(database);
        var attemptId = await AddAttemptAsync(database, userId);

        var progress = CreateProgress(userId, attemptId);
        progress.WrongMoves = -1;

        await AssertProgressRejectedAsync(
            database,
            progress,
            PostgresErrorCodes.CheckViolation,
            "CK_ProfileProgress_WrongMoves");
    }

    [PostgresFact]
    public async Task Database_rejects_duplicate_daily_xp()
    {
        await AssertDuplicateKindRejectedAsync("daily");
    }

    [PostgresFact]
    public async Task Database_rejects_duplicate_bonus_xp()
    {
        await AssertDuplicateKindRejectedAsync("bonus");
    }

    [PostgresFact]
    public async Task Database_allows_daily_and_bonus_xp_on_same_day()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await AddUserAsync(database);

        var dailyAttemptId =
            await AddAttemptAsync(database, userId);

        var bonusAttemptId =
            await AddAttemptAsync(database, userId);

        await AddProgressAsync(
            database,
            CreateProgress(userId, dailyAttemptId, "daily"));

        await AddProgressAsync(
            database,
            CreateProgress(userId, bonusAttemptId, "bonus"));

        await using var context = database.CreateContext();

        var rows = await context.ProfileProgress
            .Where(x => x.UserId == userId)
            .ToListAsync();

        Assert.Equal(2, rows.Count);
        Assert.Single(rows.Where(x => x.Kind == "daily"));
        Assert.Single(rows.Where(x => x.Kind == "bonus"));
        Assert.All(rows, x => Assert.Equal(PlayedOn, x.PlayedOn));
    }

    [PostgresFact]
    public async Task Database_allows_same_kind_on_different_days()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await AddUserAsync(database);

        var firstAttemptId =
            await AddAttemptAsync(database, userId);

        var secondAttemptId =
            await AddAttemptAsync(
                database,
                userId,
                PlayedOn.AddDays(1));

        await AddProgressAsync(
            database,
            CreateProgress(userId, firstAttemptId));

        var second = CreateProgress(userId, secondAttemptId);
        second.PlayedOn = PlayedOn.AddDays(1);
        second.CreatedAtUtc = Epoch.AddDays(1);

        await AddProgressAsync(database, second);

        await using var context = database.CreateContext();

        Assert.Equal(
            2,
            await context.ProfileProgress
                .CountAsync(x => x.UserId == userId));
    }

    [PostgresFact]
    public async Task Database_allows_different_users_on_same_day()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var firstUserId = await AddUserAsync(database);
        var secondUserId = await AddUserAsync(database);

        var firstAttemptId =
            await AddAttemptAsync(database, firstUserId);

        var secondAttemptId =
            await AddAttemptAsync(database, secondUserId);

        await AddProgressAsync(
            database,
            CreateProgress(firstUserId, firstAttemptId));

        await AddProgressAsync(
            database,
            CreateProgress(secondUserId, secondAttemptId));

        await using var context = database.CreateContext();

        Assert.Equal(2, await context.ProfileProgress.CountAsync());
    }

    [PostgresFact]
    public async Task Database_rejects_duplicate_attempt_progress()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await AddUserAsync(database);
        var attemptId = await AddAttemptAsync(database, userId);

        await AddProgressAsync(
            database,
            CreateProgress(userId, attemptId, "daily"));

        // Different kind avoids the daily/bonus uniqueness constraint.
        var duplicate =
            CreateProgress(userId, attemptId, "bonus");

        await AssertProgressRejectedAsync(
            database,
            duplicate,
            PostgresErrorCodes.UniqueViolation,
            "IX_ProfileProgress_UserId_PuzzleAttemptId");

        await using var context = database.CreateContext();

        Assert.Equal(1, await context.ProfileProgress.CountAsync());
    }

    [PostgresFact]
    public async Task Database_rejects_progress_for_another_users_attempt()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var ownerId = await AddUserAsync(database);
        var otherUserId = await AddUserAsync(database);

        var attemptId =
            await AddAttemptAsync(database, ownerId);

        await AssertProgressRejectedAsync(
            database,
            CreateProgress(otherUserId, attemptId),
            PostgresErrorCodes.ForeignKeyViolation,
            "FK_ProfileProgress_AttemptOwner");
    }

    [PostgresFact]
    public async Task Database_rejects_progress_for_guest_attempt()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await AddUserAsync(database);

        var guestAttemptId =
            await AddAttemptAsync(database, null);

        await AssertProgressRejectedAsync(
            database,
            CreateProgress(userId, guestAttemptId),
            PostgresErrorCodes.ForeignKeyViolation,
            "FK_ProfileProgress_AttemptOwner");

        await using var context = database.CreateContext();

        var attempt = await context.PuzzleAttempts
            .SingleAsync(x => x.Id == guestAttemptId);

        Assert.Null(attempt.UserId);
        Assert.Empty(await context.ProfileProgress.ToListAsync());
    }

    [PostgresFact]
    public async Task Database_allows_progress_for_correct_attempt_owner()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await AddUserAsync(database);
        var attemptId = await AddAttemptAsync(database, userId);

        await AddProgressAsync(
            database,
            CreateProgress(userId, attemptId));

        await using var context = database.CreateContext();

        var progress = await context.ProfileProgress.SingleAsync();

        Assert.Equal(userId, progress.UserId);
        Assert.Equal(attemptId, progress.PuzzleAttemptId);
        Assert.Equal(175, progress.Xp);
    }

    [PostgresFact]
    public async Task Database_rejects_changing_attempt_owner_with_progress()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var ownerId = await AddUserAsync(database);
        var otherUserId = await AddUserAsync(database);

        var attemptId =
            await AddAttemptAsync(database, ownerId);

        await AddProgressAsync(
            database,
            CreateProgress(ownerId, attemptId));

        await using (var context = database.CreateContext())
        {
            var attempt = await context.PuzzleAttempts
                .SingleAsync(x => x.Id == attemptId);

            attempt.UserId = otherUserId;

            var exception =
                await Assert.ThrowsAsync<DbUpdateException>(
                    () => context.SaveChangesAsync());

            var postgres =
                Assert.IsType<PostgresException>(
                    exception.InnerException);

            Assert.Equal(
                PostgresErrorCodes.ForeignKeyViolation,
                postgres.SqlState);

            Assert.Equal(
                "FK_ProfileProgress_AttemptOwner",
                postgres.ConstraintName);
        }

        await using var verification = database.CreateContext();

        Assert.Equal(
            ownerId,
            (await verification.PuzzleAttempts.SingleAsync()).UserId);

        Assert.Equal(
            ownerId,
            (await verification.ProfileProgress.SingleAsync()).UserId);
    }

    [PostgresFact]
    public async Task Deleting_attempt_cascades_to_profile_progress()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await AddUserAsync(database);
        var attemptId = await AddAttemptAsync(database, userId);

        await AddProgressAsync(
            database,
            CreateProgress(userId, attemptId));

        await AddAchievementAsync(
            database,
            userId,
            "first_solve");

        await using (var context = database.CreateContext())
        {
            var deleted = await context.PuzzleAttempts
                .Where(x => x.Id == attemptId)
                .ExecuteDeleteAsync();

            Assert.Equal(1, deleted);
        }

        await using var verification = database.CreateContext();

        Assert.Empty(
            await verification.PuzzleAttempts.ToListAsync());

        Assert.Empty(
            await verification.ProfileProgress.ToListAsync());

        // Permanent achievements must remain earned.
        Assert.Single(
            await verification.UserAchievements.ToListAsync());

        Assert.True(
            await verification.Users.AnyAsync(x => x.Id == userId));
    }

    [PostgresFact]
    public async Task Direct_user_deletion_preserves_database_integrity()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await AddUserAsync(database);
        var otherUserId = await AddUserAsync(database);

        var attemptId =
            await AddAttemptAsync(database, userId);

        var otherAttemptId =
            await AddAttemptAsync(database, otherUserId);

        await AddProgressAsync(
            database,
            CreateProgress(userId, attemptId));

        await AddProgressAsync(
            database,
            CreateProgress(otherUserId, otherAttemptId));

        await AddAchievementAsync(
            database,
            userId,
            "first_solve");

        await AddAchievementAsync(
            database,
            otherUserId,
            "first_solve");

        await using (var context = database.CreateContext())
        {
            var deleted = await context.Users
                .Where(x => x.Id == userId)
                .ExecuteDeleteAsync();

            Assert.Equal(1, deleted);
        }

        await using var verification = database.CreateContext();

        Assert.False(
            await verification.Users.AnyAsync(x => x.Id == userId));

        Assert.False(
            await verification.ProfileProgress
                .AnyAsync(x => x.UserId == userId));

        Assert.False(
            await verification.UserAchievements
                .AnyAsync(x => x.UserId == userId));

        // PuzzleAttempt.UserId uses ON DELETE SET NULL.
        var oldAttempt = await verification.PuzzleAttempts
            .SingleAsync(x => x.Id == attemptId);

        Assert.Null(oldAttempt.UserId);

        Assert.True(
            await verification.Users
                .AnyAsync(x => x.Id == otherUserId));

        Assert.Equal(
            otherUserId,
            (await verification.ProfileProgress.SingleAsync()).UserId);

        Assert.Equal(
            otherUserId,
            (await verification.UserAchievements.SingleAsync()).UserId);
    }

    [PostgresFact]
    public async Task Database_rejects_invalid_achievement_identifiers()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await AddUserAsync(database);

        var invalidIds = new[]
        {
            "",
            " ",
            "FIRST_SOLVE",
            "First_solve",
            "1_first_solve",
            "_first_solve",
            "first-solve",
            "first solve",
            " first_solve",
            "first_solve ",
            "first.solve"
        };

        foreach (var achievementId in invalidIds)
        {
            await using var context = database.CreateContext();

            context.UserAchievements.Add(
                new UserAchievement
                {
                    UserId = userId,
                    AchievementId = achievementId,
                    UnlockedAtUtc = Epoch
                });

            var exception =
                await Assert.ThrowsAsync<DbUpdateException>(
                    () => context.SaveChangesAsync());

            var postgres =
                Assert.IsType<PostgresException>(
                    exception.InnerException);

            Assert.Equal(
                PostgresErrorCodes.CheckViolation,
                postgres.SqlState);

            Assert.Equal(
                "CK_UserAchievements_AchievementId",
                postgres.ConstraintName);
        }

        await using var verification = database.CreateContext();

        Assert.Empty(
            await verification.UserAchievements.ToListAsync());
    }

    [PostgresFact]
    public async Task Database_allows_valid_achievement_identifiers()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await AddUserAsync(database);

        var validIds = new[]
        {
            "first_solve",
            "daily_365",
            "streak_100",
            "xp_50000",
            "bonus_50",
            "perfect_10",
            "no_hint_25",
            "future_achievement_1"
        };

        foreach (var achievementId in validIds)
        {
            await AddAchievementAsync(
                database,
                userId,
                achievementId);
        }

        await using var context = database.CreateContext();

        Assert.Equal(
            validIds.Length,
            await context.UserAchievements.CountAsync());
    }

    [PostgresFact]
    public async Task Database_rejects_duplicate_achievement()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await AddUserAsync(database);

        await AddAchievementAsync(
            database,
            userId,
            "first_solve");

        await using (var context = database.CreateContext())
        {
            context.UserAchievements.Add(
                new UserAchievement
                {
                    UserId = userId,
                    AchievementId = "first_solve",
                    UnlockedAtUtc = Epoch.AddDays(1)
                });

            var exception =
                await Assert.ThrowsAsync<DbUpdateException>(
                    () => context.SaveChangesAsync());

            var postgres =
                Assert.IsType<PostgresException>(
                    exception.InnerException);

            Assert.Equal(
                PostgresErrorCodes.UniqueViolation,
                postgres.SqlState);

            Assert.Equal(
                "IX_UserAchievements_UserId_AchievementId",
                postgres.ConstraintName);
        }

        await using var verification = database.CreateContext();

        var achievement =
            await verification.UserAchievements.SingleAsync();

        Assert.Equal(Epoch, achievement.UnlockedAtUtc);
    }

    [PostgresFact]
    public async Task Database_allows_same_achievement_for_different_users()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var firstUserId = await AddUserAsync(database);
        var secondUserId = await AddUserAsync(database);

        await AddAchievementAsync(
            database,
            firstUserId,
            "first_solve");

        await AddAchievementAsync(
            database,
            secondUserId,
            "first_solve");

        await using var context = database.CreateContext();

        Assert.Equal(
            2,
            await context.UserAchievements.CountAsync());
    }

    private static async Task AssertDuplicateKindRejectedAsync(
        string kind)
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await AddUserAsync(database);

        var firstAttemptId =
            await AddAttemptAsync(database, userId);

        var secondAttemptId =
            await AddAttemptAsync(database, userId);

        await AddProgressAsync(
            database,
            CreateProgress(userId, firstAttemptId, kind));

        await AssertProgressRejectedAsync(
            database,
            CreateProgress(userId, secondAttemptId, kind),
            PostgresErrorCodes.UniqueViolation,
            "IX_ProfileProgress_UserId_PlayedOn_Kind");

        await using var context = database.CreateContext();

        var remaining =
            await context.ProfileProgress.SingleAsync();

        Assert.Equal(firstAttemptId, remaining.PuzzleAttemptId);
        Assert.Equal(kind, remaining.Kind);
        Assert.Equal(175, remaining.Xp);
    }

    private static async Task AssertProgressRejectedAsync(
        PostgresTestDatabase database,
        ProfileProgress progress,
        string expectedSqlState,
        string expectedConstraint)
    {
        await using var context = database.CreateContext();

        context.ProfileProgress.Add(progress);

        var exception =
            await Assert.ThrowsAsync<DbUpdateException>(
                () => context.SaveChangesAsync());

        var postgres =
            Assert.IsType<PostgresException>(
                exception.InnerException);

        Assert.Equal(expectedSqlState, postgres.SqlState);
        Assert.Equal(expectedConstraint, postgres.ConstraintName);
    }

    private static ProfileProgress CreateProgress(
        int userId,
        int attemptId,
        string kind = "daily")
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

    private static async Task AddProgressAsync(
        PostgresTestDatabase database,
        ProfileProgress progress)
    {
        await using var context = database.CreateContext();

        context.ProfileProgress.Add(progress);

        await context.SaveChangesAsync();
    }

    private static async Task AddAchievementAsync(
        PostgresTestDatabase database,
        int userId,
        string achievementId)
    {
        await using var context = database.CreateContext();

        context.UserAchievements.Add(
            new UserAchievement
            {
                UserId = userId,
                AchievementId = achievementId,
                UnlockedAtUtc = Epoch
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
            FirstName = "Test",
            LastName = "User",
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
        DateOnly? playedOn = null)
    {
        await using var context = database.CreateContext();

        var date = playedOn ?? PlayedOn;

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
            PlayedOn = date,
            SubmittedAtUtc =
                date.ToDateTime(
                    new TimeOnly(12, 0),
                    DateTimeKind.Utc),
            Seconds = 10,
            WrongMoves = 0,
            UsedHint = false,
            Score = 500m
        };

        context.PuzzleAttempts.Add(attempt);

        await context.SaveChangesAsync();

        return attempt.Id;
    }
}