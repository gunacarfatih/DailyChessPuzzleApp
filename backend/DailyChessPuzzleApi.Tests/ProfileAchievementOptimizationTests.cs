using System.Data.Common;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services;
using DailyChessPuzzleApi.Services.Interfaces;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Logging.Abstractions;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class ProfileAchievementOptimizationTests
{
    private static readonly string[] AchievementIds =
    [
        "first_solve",
        "daily_10",
        "daily_50",
        "daily_100",
        "daily_365",
        "streak_3",
        "streak_7",
        "streak_30",
        "streak_100",
        "bonus_1",
        "bonus_10",
        "bonus_50",
        "perfect_1",
        "perfect_10",
        "perfect_50",
        "solves_25",
        "solves_250",
        "solves_1000",
        "xp_500",
        "xp_2500",
        "xp_10000",
        "xp_50000",
        "hard_1",
        "hard_10",
        "hard_50",
        "no_hint_25",
        "no_wrong_25",
        "mixed_10",
        "streak_14",
        "streak_60"
    ];

    [PostgresFact]
    public async Task All_achievements_unlocked_skips_statistics_query()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await SeedAsync(database);

        var interceptor = new StatisticsQueryInterceptor();

        await CompleteDailyAsync(
            database, userId, interceptor);

        Assert.Equal(0, interceptor.StatisticsQueryCount);

        await using var context = database.CreateContext();

        Assert.Equal(
            30,
            await context.UserAchievements.CountAsync(
                x => x.UserId == userId));
    }

    [PostgresFact]
    public async Task Early_exit_preserves_daily_xp_and_streak()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await SeedAsync(database);

        var interceptor = new StatisticsQueryInterceptor();

        await CompleteDailyAsync(
            database, userId, interceptor);

        await using var context = database.CreateContext();

        var progress = await context.ProfileProgress
            .AsNoTracking()
            .SingleAsync(x => x.UserId == userId);

        Assert.Equal("daily", progress.Kind);
        Assert.Equal(175, progress.Xp);

        var streak = await context.UserStreaks
            .AsNoTracking()
            .SingleAsync(x => x.UserId == userId);

        Assert.Equal(1, streak.CurrentStreak);
        Assert.Equal(1, streak.BestStreak);
        Assert.Equal(progress.PlayedOn, streak.LastSolvedOn);

        Assert.Equal(0, interceptor.StatisticsQueryCount);
    }

    [PostgresFact]
    public async Task Early_exit_preserves_bonus_xp()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await SeedAsync(database);

        await CompleteDailyAsync(database, userId);

        var interceptor = new StatisticsQueryInterceptor();

        await using (var context =
            database.CreateContext(interceptor))
        {
            var service = CreateService(context);

            var bonus = await service.StartBonusAsync(userId);

            Assert.True(bonus.IsEligible);

            var move = await service.SubmitBonusMoveAsync(
                new PuzzleMoveRequest
                {
                    Uci = "e7e5",
                    ExpectedMoveIndex = 1
                },
                userId);

            Assert.True(move.IsSolved);

            var result = await service.SubmitBonusAsync(userId);

            Assert.True(result.IsCompleted);
        }

        await using var verification = database.CreateContext();

        var progress = await verification.ProfileProgress
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .ToListAsync();

        Assert.Equal(2, progress.Count);
        Assert.Equal(375, progress.Sum(x => x.Xp));

        var bonusProgress = Assert.Single(
            progress, x => x.Kind == "bonus");

        Assert.Equal(200, bonusProgress.Xp);

        var streak = await verification.UserStreaks
            .AsNoTracking()
            .SingleAsync(x => x.UserId == userId);

        Assert.Equal(1, streak.CurrentStreak);
        Assert.Equal(1, streak.BestStreak);

        Assert.Equal(0, interceptor.StatisticsQueryCount);
    }

    [PostgresFact]
    public async Task Missing_achievement_executes_statistics_query()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await SeedAsync(
            database,
            missingAchievement: "first_solve");

        var interceptor = new StatisticsQueryInterceptor();

        await CompleteDailyAsync(
            database, userId, interceptor);

        Assert.Equal(1, interceptor.StatisticsQueryCount);

        await using var context = database.CreateContext();

        var achievements = await context.UserAchievements
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .ToListAsync();

        Assert.Equal(30, achievements.Count);

        Assert.Single(
            achievements, x => x.AchievementId == "first_solve");
    }

    [PostgresFact]
    public async Task Unknown_achievement_does_not_trigger_early_exit()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await SeedAsync(
            database,
            missingAchievement: "first_solve",
            includeUnknownAchievement: true);

        var interceptor = new StatisticsQueryInterceptor();

        await CompleteDailyAsync(
            database, userId, interceptor);

        Assert.Equal(1, interceptor.StatisticsQueryCount);

        await using var context = database.CreateContext();

        var achievements = await context.UserAchievements
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .Select(x => x.AchievementId)
            .ToListAsync();

        Assert.Equal(31, achievements.Count);

        Assert.Contains("first_solve", achievements);
        Assert.Contains("unknown_test_achievement", achievements);

        Assert.All(
            AchievementIds,
            id => Assert.Contains(id, achievements));
    }

    [PostgresFact]
    public async Task Early_exit_preserves_original_unlock_timestamps()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var userId = await SeedAsync(database);

        Dictionary<string, DateTime> originalAchievements;

        await using (var context = database.CreateContext())
        {
            originalAchievements = await context.UserAchievements
                .AsNoTracking()
                .Where(x => x.UserId == userId)
                .ToDictionaryAsync(
                    x => x.AchievementId,
                    x => x.UnlockedAtUtc);
        }

        var interceptor = new StatisticsQueryInterceptor();

        await CompleteDailyAsync(
            database, userId, interceptor);

        await using var verification = database.CreateContext();

        var finalAchievements = await verification.UserAchievements
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .ToListAsync();

        Assert.Equal(30, finalAchievements.Count);

        Assert.All(finalAchievements, achievement =>
        {
            Assert.Equal(
                originalAchievements[achievement.AchievementId],
                achievement.UnlockedAtUtc);
        });

        Assert.Equal(0, interceptor.StatisticsQueryCount);
    }

    private static async Task<int> SeedAsync(
        PostgresTestDatabase database,
        string? missingAchievement = null,
        bool includeUnknownAchievement = false)
    {
        await using var context = database.CreateContext();

        var now = DateTime.UtcNow;
        var today = DateOnly.FromDateTime(now);

        var user = new User
        {
            Username = "achievement-optimization-user",
            FirstName = "Achievement",
            LastName = "Optimization",
            Email = "achievement-optimization@example.test",
            EmailVerified = true,
            CreatedAtUtc = now.AddDays(-400)
        };

        var dailyPuzzle = CreatePuzzle(
            "achievement-optimization-daily",
            1200);

        var bonusPuzzle = CreatePuzzle(
            "achievement-optimization-bonus",
            2600);

        context.Users.Add(user);

        context.Puzzles.AddRange(
            dailyPuzzle,
            bonusPuzzle);

        context.DailyPuzzles.Add(new DailyPuzzle
        {
            Puzzle = dailyPuzzle,
            PuzzleDate = today,
            Audience = PuzzleAudience.Registered
        });

        await context.SaveChangesAsync();

        var achievements = AchievementIds
            .Where(id => id != missingAchievement)
            .Select(id => new UserAchievement
            {
                UserId = user.Id,
                AchievementId = id,
                UnlockedAtUtc = now.AddDays(-1)
            })
            .ToList();

        if (includeUnknownAchievement)
        {
            achievements.Add(new UserAchievement
            {
                UserId = user.Id,
                AchievementId = "unknown_test_achievement",
                UnlockedAtUtc = now.AddDays(-1)
            });
        }

        context.UserAchievements.AddRange(achievements);

        await context.SaveChangesAsync();

        return user.Id;
    }

    private static async Task CompleteDailyAsync(
        PostgresTestDatabase database,
        int userId,
        params IInterceptor[] interceptors)
    {
        await using var context =
            database.CreateContext(interceptors);

        var service = CreateService(context);

        var session = await service.StartSessionAsync(
            userId,
            null);

        Assert.NotNull(session.SessionId);

        var result = await service.SubmitMoveAsync(
            new PuzzleMoveRequest
            {
                SessionId = session.SessionId,
                Uci = "e7e5",
                ExpectedMoveIndex = 1
            },
            userId);

        Assert.True(result.IsCompleted);
        Assert.Equal(0, result.WrongMoves);
        Assert.False(result.UsedHint);
    }

    private static PuzzleService CreateService(
        ApplicationDbContext context) =>
        new(
            context,
            NullLogger<PuzzleService>.Instance,
            new NoOpDailyPuzzleService(),
            new MemoryCache(new MemoryCacheOptions()),
            TestGameSessionStore.Create(context));

    private static Puzzle CreatePuzzle(
        string lichessPuzzleId,
        int rating) =>
        new()
        {
            LichessPuzzleId = lichessPuzzleId,
            Fen = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
            Moves = "e2e4 e7e5",
            Rating = rating,
            Popularity = 100,
            Themes = "opening",
            IsActive = true
        };

    private sealed class StatisticsQueryInterceptor
        : DbCommandInterceptor
    {
        private int _statisticsQueryCount;

        public int StatisticsQueryCount =>
            Volatile.Read(ref _statisticsQueryCount);

        private void Inspect(DbCommand command)
        {
            var sql = command.CommandText;

            if (sql.Contains(
                    "\"ProfileProgress\"",
                    StringComparison.OrdinalIgnoreCase) &&
                sql.Contains(
                    "GROUP BY",
                    StringComparison.OrdinalIgnoreCase) &&
                sql.Contains(
                    "SUM(",
                    StringComparison.OrdinalIgnoreCase))
            {
                Interlocked.Increment(
                    ref _statisticsQueryCount);
            }
        }

        public override InterceptionResult<DbDataReader>
            ReaderExecuting(
                DbCommand command,
                CommandEventData eventData,
                InterceptionResult<DbDataReader> result)
        {
            Inspect(command);

            return result;
        }

        public override ValueTask<InterceptionResult<DbDataReader>>
            ReaderExecutingAsync(
                DbCommand command,
                CommandEventData eventData,
                InterceptionResult<DbDataReader> result,
                CancellationToken cancellationToken = default)
        {
            Inspect(command);

            return ValueTask.FromResult(result);
        }
    }

    private sealed class NoOpDailyPuzzleService
        : IDailyPuzzleService
    {
        public Task AssignDailyPuzzleAsync(
            DateOnly puzzleDate,
            CancellationToken cancellationToken = default)
            => Task.CompletedTask;
    }
}