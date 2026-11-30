using System.Data.Common;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class UserStreakOptimizationTests
{
    [PostgresFact]
    public async Task First_daily_completion_creates_streak()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();

        var userId = await CreateUserAsync(context);
        var today = UtcToday();

        await AddDailyAsync(context, userId, today);

        var streak = await UpdateAsync(
            context, userId, today);

        AssertStreak(streak, today, 1, 1, 0);

        await AssertMatchesFullCalculationAsync(
            context, userId, streak, today);
    }

    [PostgresFact]
    public async Task Consecutive_day_uses_incremental_update_without_history_query()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var today = UtcToday();

        var userId = await SeedRunAsync(
            database, today.AddDays(-1), 3);

        var interceptor = new HistoryQueryInterceptor();

        await using var context =
            database.CreateContext(interceptor);

        await AddDailyAsync(context, userId, today);

        interceptor.Reset();

        var streak = await UpdateAsync(
            context, userId, today);

        AssertStreak(streak, today, 4, 4, 0);

        Assert.Equal(0, interceptor.HistoryQueryCount);

        await AssertMatchesFullCalculationAsync(
            context, userId, streak, today);
    }

    [PostgresFact]
    public async Task Reprocessing_same_day_does_not_increment_streak()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var today = UtcToday();

        var userId = await SeedRunAsync(
            database, today, 7);

        var interceptor = new HistoryQueryInterceptor();

        await using var context =
            database.CreateContext(interceptor);

        var original = await context.UserStreaks
            .AsNoTracking()
            .SingleAsync(x => x.UserId == userId);

        var streak = await UpdateAsync(
            context, userId, today);

        AssertStreak(streak, today, 7, 7, 100);

        Assert.Equal(
            original.SevenDayRewardedAtUtc,
            streak.SevenDayRewardedAtUtc);

        Assert.Equal(0, interceptor.HistoryQueryCount);

        await AssertMatchesFullCalculationAsync(
            context, userId, streak, today);
    }

    [PostgresFact]
    public async Task Gap_restarts_current_streak_and_preserves_rewards()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var today = UtcToday();

        var userId = await SeedRunAsync(
            database, today.AddDays(-3), 30);

        var interceptor = new HistoryQueryInterceptor();

        await using var context =
            database.CreateContext(interceptor);

        var original = await context.UserStreaks
            .AsNoTracking()
            .SingleAsync(x => x.UserId == userId);

        await AddDailyAsync(context, userId, today);

        interceptor.Reset();

        var streak = await UpdateAsync(
            context, userId, today);

        AssertStreak(streak, today, 1, 30, 600);

        Assert.Equal(
            original.SevenDayRewardedAtUtc,
            streak.SevenDayRewardedAtUtc);

        Assert.Equal(
            original.ThirtyDayRewardedAtUtc,
            streak.ThirtyDayRewardedAtUtc);

        Assert.Equal(1, interceptor.ExistsQueryCount);
        Assert.Equal(0, interceptor.FullHistoryQueryCount);

        await AssertMatchesFullCalculationAsync(
            context, userId, streak, today);
    }

    [PostgresFact]
    public async Task Historical_completion_bridges_two_streaks()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var today = UtcToday();

        var interceptor = new HistoryQueryInterceptor();

        await using var context =
            database.CreateContext(interceptor);

        var userId = await CreateUserAsync(context);

        await AddDailyAsync(
            context, userId, today.AddDays(-4));

        await AddDailyAsync(
            context, userId, today.AddDays(-3));

        await AddDailyAsync(
            context, userId, today.AddDays(-1));

        await AddDailyAsync(
            context, userId, today);

        var initial = await UpdateAsync(
            context, userId, playedOn: null);

        AssertStreak(initial, today, 2, 2, 0);

        var missingDay = today.AddDays(-2);

        await AddDailyAsync(
            context, userId, missingDay);

        interceptor.Reset();

        var streak = await UpdateAsync(
            context, userId, missingDay);

        AssertStreak(streak, today, 5, 5, 0);

        Assert.Equal(1, interceptor.FullHistoryQueryCount);

        await AssertMatchesFullCalculationAsync(
            context, userId, streak, today);
    }

    [PostgresFact]
    public async Task Unprocessed_intermediate_dates_trigger_full_recalculation()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var today = UtcToday();

        var userId = await SeedRunAsync(
            database, today.AddDays(-3), 3);

        var interceptor = new HistoryQueryInterceptor();

        await using var context =
            database.CreateContext(interceptor);

        // Simulate previously unprocessed daily records.
        await AddDailyAsync(
            context, userId, today.AddDays(-2));

        await AddDailyAsync(
            context, userId, today.AddDays(-1));

        await AddDailyAsync(
            context, userId, today);

        interceptor.Reset();

        var streak = await UpdateAsync(
            context, userId, today);

        AssertStreak(streak, today, 6, 6, 0);

        Assert.Equal(1, interceptor.ExistsQueryCount);
        Assert.Equal(1, interceptor.FullHistoryQueryCount);

        await AssertMatchesFullCalculationAsync(
            context, userId, streak, today);
    }

    [PostgresFact]
    public async Task Future_completion_does_not_increase_streak()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var today = UtcToday();

        var userId = await SeedRunAsync(
            database, today, 6);

        var interceptor = new HistoryQueryInterceptor();

        await using var context =
            database.CreateContext(interceptor);

        var tomorrow = today.AddDays(1);

        await AddDailyAsync(
            context, userId, tomorrow);

        interceptor.Reset();

        var streak = await UpdateAsync(
            context, userId, tomorrow);

        AssertStreak(streak, today, 6, 6, 0);

        Assert.Null(streak.SevenDayRewardedAtUtc);
        Assert.Null(streak.ThirtyDayRewardedAtUtc);

        Assert.Equal(1, interceptor.FullHistoryQueryCount);

        await AssertMatchesFullCalculationAsync(
            context, userId, streak, today);
    }

    [PostgresFact]
    public async Task Missing_streak_state_is_rebuilt_from_history()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var interceptor = new HistoryQueryInterceptor();

        await using var context =
            database.CreateContext(interceptor);

        var userId = await CreateUserAsync(context);
        var today = UtcToday();

        for (var offset = 6; offset >= 0; offset--)
        {
            await AddDailyAsync(
                context,
                userId,
                today.AddDays(-offset));
        }

        Assert.False(
            await context.UserStreaks.AnyAsync(
                x => x.UserId == userId));

        interceptor.Reset();

        var streak = await UpdateAsync(
            context, userId, today);

        AssertStreak(streak, today, 7, 7, 100);

        Assert.Equal(1, interceptor.FullHistoryQueryCount);

        Assert.NotNull(streak.SevenDayRewardedAtUtc);

        await AssertMatchesFullCalculationAsync(
            context, userId, streak, today);
    }

    [PostgresFact]
    public async Task Incremental_update_awards_seven_day_reward()
    {
        await VerifyIncrementalMilestoneAsync(
            previousLength: 6,
            expectedLength: 7,
            expectedReward: 100);
    }

    [PostgresFact]
    public async Task Incremental_update_awards_thirty_day_reward()
    {
        await VerifyIncrementalMilestoneAsync(
            previousLength: 29,
            expectedLength: 30,
            expectedReward: 600);
    }

    [PostgresFact]
    public async Task Incremental_update_requires_active_transaction()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();

        var userId = await CreateUserAsync(context);

        await Assert.ThrowsAsync<InvalidOperationException>(
            () => UserStreakService.UpdateAsync(
                context,
                userId,
                UtcToday(),
                DateTime.UtcNow,
                CancellationToken.None));

        Assert.False(
            await context.UserStreaks.AnyAsync(
                x => x.UserId == userId));
    }

    [PostgresFact]
    public async Task Incremental_update_rejects_non_utc_completion_time()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();

        var userId = await CreateUserAsync(context);

        await using var transaction =
            await context.Database.BeginTransactionAsync();

        var nonUtc = DateTime.SpecifyKind(
            DateTime.UtcNow,
            DateTimeKind.Unspecified);

        await Assert.ThrowsAsync<ArgumentException>(
            () => UserStreakService.UpdateAsync(
                context,
                userId,
                UtcToday(),
                nonUtc,
                CancellationToken.None));

        await transaction.RollbackAsync();

        Assert.False(
            await context.UserStreaks.AnyAsync(
                x => x.UserId == userId));
    }

    // ---------------------------------------------------------
    // HELPERS
    // ---------------------------------------------------------

    private static DateOnly UtcToday()
        => DateOnly.FromDateTime(DateTime.UtcNow);

    private static async Task<int> CreateUserAsync(
        ApplicationDbContext context)
    {
        var suffix = Guid.NewGuid().ToString("N");

        var user = new User
        {
            Username = $"streak-{suffix}",
            FirstName = "Streak",
            LastName = "Optimization",
            Email = $"streak-{suffix}@example.test",
            EmailVerified = true,
            CreatedAtUtc = DateTime.UtcNow.AddDays(-400)
        };

        context.Users.Add(user);

        await context.SaveChangesAsync();

        return user.Id;
    }

    private static async Task AddDailyAsync(
        ApplicationDbContext context,
        int userId,
        DateOnly playedOn)
    {
        var completedAtUtc = playedOn.ToDateTime(
            new TimeOnly(0, 0),
            DateTimeKind.Utc);

        var puzzle = new Puzzle
        {
            LichessPuzzleId = Guid.NewGuid().ToString("N"),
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
            SubmittedAtUtc = completedAtUtc,
            WrongMoves = 0,
            UsedHint = false,
            Seconds = 20,
            Score = 500m,
            CountryCode = "TR"
        };

        var progress = new ProfileProgress
        {
            UserId = userId,
            PuzzleAttempt = attempt,
            Kind = "daily",
            PlayedOn = playedOn,
            CreatedAtUtc = completedAtUtc,
            DifficultyBonus = 25,
            WrongMoves = 0,
            UsedHint = false,
            Xp = 175
        };

        context.Puzzles.Add(puzzle);
        context.PuzzleAttempts.Add(attempt);
        context.ProfileProgress.Add(progress);

        await context.SaveChangesAsync();
    }

    private static async Task<int> SeedRunAsync(
        PostgresTestDatabase database,
        DateOnly end,
        int length)
    {
        await using var context = database.CreateContext();

        var userId = await CreateUserAsync(context);

        for (var offset = length - 1; offset >= 0; offset--)
        {
            await AddDailyAsync(
                context,
                userId,
                end.AddDays(-offset));
        }

        await UpdateAsync(
            context, userId, playedOn: null);

        return userId;
    }

    private static async Task<UserStreak> UpdateAsync(
        ApplicationDbContext context,
        int userId,
        DateOnly? playedOn)
    {
        await using var transaction =
            await context.Database.BeginTransactionAsync();

        await context.Users
            .FromSqlInterpolated(
                $"""
                SELECT *
                FROM "Users"
                WHERE "Id" = {userId}
                FOR UPDATE
                """)
            .ToListAsync();

        var now = DateTime.UtcNow;

        var completedAtUtc = new DateTime(
            now.Ticks - (now.Ticks % 10),
            DateTimeKind.Utc);

        var streak = playedOn.HasValue
            ? await UserStreakService.UpdateAsync(
                context,
                userId,
                playedOn.Value,
                completedAtUtc,
                CancellationToken.None)
            : await UserStreakService.UpdateAsync(
                context,
                userId,
                completedAtUtc,
                CancellationToken.None);

        await transaction.CommitAsync();

        return streak;
    }

    private static void AssertStreak(
        UserStreak streak,
        DateOnly expectedLastSolvedOn,
        int expectedCurrent,
        int expectedBest,
        int expectedReward)
    {
        Assert.Equal(
            expectedLastSolvedOn,
            streak.LastSolvedOn);

        Assert.Equal(
            expectedCurrent,
            streak.CurrentStreak);

        Assert.Equal(
            expectedBest,
            streak.BestStreak);

        Assert.Equal(
            expectedReward,
            UserStreakService.GetRewardXp(streak));

        Assert.Equal(
            expectedCurrent,
            UserStreakService.GetCurrentStreak(
                streak,
                expectedLastSolvedOn));
    }

    private static async Task AssertMatchesFullCalculationAsync(
        ApplicationDbContext context,
        int userId,
        UserStreak actual,
        DateOnly today)
    {
        var rows = await context.ProfileProgress
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .ToListAsync();

        var expected = StreakCalculator.Calculate(
            rows, today);

        Assert.Equal(
            expected.LatestStreak,
            actual.CurrentStreak);

        Assert.Equal(
            expected.BestStreak,
            actual.BestStreak);

        Assert.Equal(
            expected.LastSolvedOn,
            actual.LastSolvedOn);

        Assert.Equal(
            expected.MilestoneXp,
            UserStreakService.GetRewardXp(actual));

        Assert.Equal(
            expected.CurrentStreak,
            UserStreakService.GetCurrentStreak(
                actual, today));

        var persisted = await context.UserStreaks
            .AsNoTracking()
            .SingleAsync(x => x.UserId == userId);

        Assert.Equal(
            actual.CurrentStreak,
            persisted.CurrentStreak);

        Assert.Equal(
            actual.BestStreak,
            persisted.BestStreak);

        Assert.Equal(
            actual.LastSolvedOn,
            persisted.LastSolvedOn);

        Assert.Equal(
            actual.SevenDayRewardedAtUtc,
            persisted.SevenDayRewardedAtUtc);

        Assert.Equal(
            actual.ThirtyDayRewardedAtUtc,
            persisted.ThirtyDayRewardedAtUtc);
    }

    private static async Task VerifyIncrementalMilestoneAsync(
        int previousLength,
        int expectedLength,
        int expectedReward)
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        var today = UtcToday();

        var userId = await SeedRunAsync(
            database,
            today.AddDays(-1),
            previousLength);

        var interceptor = new HistoryQueryInterceptor();

        await using var context =
            database.CreateContext(interceptor);

        var original = await context.UserStreaks
            .AsNoTracking()
            .SingleAsync(x => x.UserId == userId);

        await AddDailyAsync(
            context, userId, today);

        interceptor.Reset();

        var streak = await UpdateAsync(
            context, userId, today);

        AssertStreak(
            streak,
            today,
            expectedLength,
            expectedLength,
            expectedReward);

        Assert.Equal(0, interceptor.HistoryQueryCount);

        Assert.NotNull(streak.SevenDayRewardedAtUtc);

        if (expectedLength >= 30)
        {
            Assert.NotNull(streak.ThirtyDayRewardedAtUtc);

            Assert.Equal(
                original.SevenDayRewardedAtUtc,
                streak.SevenDayRewardedAtUtc);
        }
        else
        {
            Assert.Null(streak.ThirtyDayRewardedAtUtc);
        }

        var sevenReward = streak.SevenDayRewardedAtUtc;
        var thirtyReward = streak.ThirtyDayRewardedAtUtc;

        // Reprocessing must not grant a second reward.
        interceptor.Reset();

        var repeated = await UpdateAsync(
            context, userId, today);

        AssertStreak(
            repeated,
            today,
            expectedLength,
            expectedLength,
            expectedReward);

        Assert.Equal(
            sevenReward,
            repeated.SevenDayRewardedAtUtc);

        Assert.Equal(
            thirtyReward,
            repeated.ThirtyDayRewardedAtUtc);

        Assert.Equal(0, interceptor.HistoryQueryCount);

        await AssertMatchesFullCalculationAsync(
            context, userId, repeated, today);
    }

    private sealed class HistoryQueryInterceptor
        : DbCommandInterceptor
    {
        public int HistoryQueryCount { get; private set; }

        public int ExistsQueryCount { get; private set; }

        public int FullHistoryQueryCount { get; private set; }

        public void Reset()
        {
            HistoryQueryCount = 0;
            ExistsQueryCount = 0;
            FullHistoryQueryCount = 0;
        }

        private void Inspect(DbCommand command)
        {
            var sql = command.CommandText;

            if (!sql.TrimStart().StartsWith(
                    "SELECT",
                    StringComparison.OrdinalIgnoreCase))
            {
                return;
            }

            if (!sql.Contains(
                    "\"ProfileProgress\"",
                    StringComparison.OrdinalIgnoreCase))
            {
                return;
            }

            HistoryQueryCount++;

            if (sql.Contains(
                    "EXISTS",
                    StringComparison.OrdinalIgnoreCase))
            {
                ExistsQueryCount++;
            }
            else
            {
                FullHistoryQueryCount++;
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
}