
using System.Data.Common;
using System.Text.Json;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class ProfileStatisticsIntegrationTests
{
    // ---------------------------------------------------------
    // EMPTY PROFILE
    // ---------------------------------------------------------

    [PostgresFact]
    public async Task Empty_profile_returns_zero_statistics()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();

        var user = await CreateUserAsync(context);

        var profile = await ReadProfileAsync(context, user.Id);

        foreach (var property in new[]
        {
            "xp",
            "solved",
            "dailySolved",
            "bonusSolved",
            "perfect",
            "noHint",
            "noWrong",
            "hardSolved",
            "currentStreak",
            "bestStreak",
            "averageSeconds"
        })
        {
            Assert.Equal(0, Number(profile, property));
        }

        Assert.Equal(
            0d,
            profile.GetProperty("averageWrongMoves").GetDouble());

        Assert.Equal(
            0d,
            profile.GetProperty("levelProgress").GetDouble());

        Assert.Equal(1, Number(profile, "level"));

        Assert.Equal(
            "Bronze",
            profile.GetProperty("rank").GetString());

        Assert.Equal(30, Number(profile, "achievementCount"));
    }

    // ---------------------------------------------------------
    // MIXED STATISTICS
    // ---------------------------------------------------------

    [PostgresFact]
    public async Task Mixed_completions_return_correct_aggregate_statistics()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();

        var user = await CreateUserAsync(context);
        var today = UtcToday();

        AddCompletion(
            context, user.Id, today.AddDays(-2),
            "daily", 1000, 0, false, 10);

        AddCompletion(
            context, user.Id, today.AddDays(-1),
            "daily", 1500, 2, false, 20);

        AddCompletion(
            context, user.Id, today,
            "daily", 2500, 0, true, 30);

        AddCompletion(
            context, user.Id, today,
            "bonus", 2600, 3, true, 42);

        await context.SaveChangesAsync();

        await RecalculateStreakAsync(context, user.Id);

        var profile = await ReadProfileAsync(context, user.Id);

        Assert.Equal(625, Number(profile, "xp"));
        Assert.Equal(3, Number(profile, "level"));

        Assert.Equal(
            "Bronze",
            profile.GetProperty("rank").GetString());

        Assert.Equal(4, Number(profile, "solved"));
        Assert.Equal(3, Number(profile, "dailySolved"));
        Assert.Equal(1, Number(profile, "bonusSolved"));

        Assert.Equal(1, Number(profile, "perfect"));
        Assert.Equal(2, Number(profile, "noHint"));
        Assert.Equal(2, Number(profile, "noWrong"));
        Assert.Equal(2, Number(profile, "hardSolved"));

        Assert.Equal(3, Number(profile, "currentStreak"));
        Assert.Equal(3, Number(profile, "bestStreak"));

        Assert.Equal(26, Number(profile, "averageSeconds"));

        Assert.Equal(
            1.2d,
            profile.GetProperty("averageWrongMoves").GetDouble(),
            8);

        Assert.Equal(
            175d / 300d,
            profile.GetProperty("levelProgress").GetDouble(),
            8);
    }

    // ---------------------------------------------------------
    // AVERAGE ROUNDING
    // ---------------------------------------------------------

    [PostgresFact]
    public async Task Average_seconds_rounds_midpoint_to_lower_even_integer()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();

        var user = await CreateUserAsync(context);
        var today = UtcToday();

        AddCompletion(
            context, user.Id, today.AddDays(-1),
            "daily", 1000, 0, false, 10);

        AddCompletion(
            context, user.Id, today,
            "daily", 1000, 0, false, 11);

        await context.SaveChangesAsync();

        var profile = await ReadProfileAsync(context, user.Id);

        // Math.Round(10.5) == 10
        Assert.Equal(10, Number(profile, "averageSeconds"));
    }

    [PostgresFact]
    public async Task Average_seconds_rounds_midpoint_to_upper_even_integer()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();

        var user = await CreateUserAsync(context);
        var today = UtcToday();

        AddCompletion(
            context, user.Id, today.AddDays(-1),
            "daily", 1000, 0, false, 11);

        AddCompletion(
            context, user.Id, today,
            "daily", 1000, 0, false, 12);

        await context.SaveChangesAsync();

        var profile = await ReadProfileAsync(context, user.Id);

        // Math.Round(11.5) == 12
        Assert.Equal(12, Number(profile, "averageSeconds"));
    }

    // ---------------------------------------------------------
    // STREAK REWARD XP
    // ---------------------------------------------------------

    [PostgresFact]
    public async Task Seven_day_reward_is_included_in_total_profile_xp()
    {
        await VerifyStreakRewardAsync(
            days: 7,
            expectedReward: 100);
    }

    [PostgresFact]
    public async Task Thirty_day_rewards_are_included_in_total_profile_xp()
    {
        await VerifyStreakRewardAsync(
            days: 30,
            expectedReward: 600);
    }

    // ---------------------------------------------------------
    // USER ISOLATION
    // ---------------------------------------------------------

    [PostgresFact]
    public async Task Aggregate_statistics_are_isolated_by_user()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();

        var owner = await CreateUserAsync(context);
        var other = await CreateUserAsync(context);

        var today = UtcToday();

        AddCompletion(
            context, owner.Id, today,
            "daily", 1000, 0, false, 10);

        AddCompletion(
            context, other.Id, today,
            "daily", 2500, 3, true, 100);

        AddCompletion(
            context, other.Id, today,
            "bonus", 2600, 0, false, 200);

        await context.SaveChangesAsync();

        var ownerProfile =
            await ReadProfileAsync(context, owner.Id);

        var otherProfile =
            await ReadProfileAsync(context, other.Id);

        Assert.Equal(150, Number(ownerProfile, "xp"));
        Assert.Equal(1, Number(ownerProfile, "solved"));
        Assert.Equal(0, Number(ownerProfile, "bonusSolved"));
        Assert.Equal(0, Number(ownerProfile, "hardSolved"));
        Assert.Equal(10, Number(ownerProfile, "averageSeconds"));

        Assert.Equal(350, Number(otherProfile, "xp"));
        Assert.Equal(2, Number(otherProfile, "solved"));
        Assert.Equal(1, Number(otherProfile, "bonusSolved"));
        Assert.Equal(2, Number(otherProfile, "hardSolved"));
        Assert.Equal(150, Number(otherProfile, "averageSeconds"));

        Assert.Equal(
            1.5d,
            otherProfile.GetProperty("averageWrongMoves").GetDouble(),
            8);
    }

    // ---------------------------------------------------------
    // SQL AGGREGATION
    // ---------------------------------------------------------

    [PostgresFact]
    public async Task Profile_statistics_use_single_database_aggregate_query()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        int userId;

        await using (var seedContext = database.CreateContext())
        {
            var user = await CreateUserAsync(seedContext);
            userId = user.Id;

            AddCompletion(
                seedContext, userId, UtcToday(),
                "daily", 1000, 0, false, 20);

            await seedContext.SaveChangesAsync();
        }

        var interceptor = new QueryCaptureInterceptor();

        await using var context =
            database.CreateContext(interceptor);

        var profile = await ReadProfileAsync(context, userId);

        Assert.Equal(150, Number(profile, "xp"));

        var progressQueries = interceptor.Commands
            .Where(sql => sql.Contains(
                "\"ProfileProgress\"",
                StringComparison.OrdinalIgnoreCase))
            .ToArray();

        var aggregateQuery = Assert.Single(progressQueries);

        Assert.True(
            aggregateQuery.Contains(
                "GROUP BY",
                StringComparison.OrdinalIgnoreCase),
            aggregateQuery);

        Assert.True(
            aggregateQuery.Contains(
                "COUNT(",
                StringComparison.OrdinalIgnoreCase),
            aggregateQuery);

        Assert.True(
            aggregateQuery.Contains(
                "SUM(",
                StringComparison.OrdinalIgnoreCase),
            aggregateQuery);

        Assert.True(
            aggregateQuery.Contains(
                "AVG(",
                StringComparison.OrdinalIgnoreCase),
            aggregateQuery);

        Assert.Empty(
            context.ChangeTracker.Entries<ProfileProgress>());

        Assert.Empty(
            context.ChangeTracker.Entries<PuzzleAttempt>());
    }

    // ---------------------------------------------------------
    // HELPERS
    // ---------------------------------------------------------

    private static DateOnly UtcToday()
    {
        return DateOnly.FromDateTime(DateTime.UtcNow);
    }

    private static int Number(
        JsonElement profile,
        string property)
    {
        return profile.GetProperty(property).GetInt32();
    }

    private static async Task<JsonElement> ReadProfileAsync(
        ApplicationDbContext context,
        int userId)
    {
        var profile = await ProfileProgression.GetAsync(
            context,
            userId,
            CancellationToken.None);

        return JsonSerializer.SerializeToElement(profile);
    }

    private static async Task<User> CreateUserAsync(
        ApplicationDbContext context)
    {
        var suffix = Guid.NewGuid().ToString("N");

        var user = new User
        {
            Username = $"stats-{suffix}",
            FirstName = "Statistics",
            LastName = "Test",
            Email = $"stats-{suffix}@example.test",
            EmailVerified = true,
            CreatedAtUtc = DateTime.UtcNow
        };

        context.Users.Add(user);

        await context.SaveChangesAsync();

        return user;
    }

    private static void AddCompletion(
        ApplicationDbContext context,
        int userId,
        DateOnly playedOn,
        string kind,
        int rating,
        int wrongMoves,
        bool usedHint,
        int seconds)
    {
        var completedAtUtc = playedOn.ToDateTime(
            new TimeOnly(0, 0),
            DateTimeKind.Utc);

        var puzzle = new Puzzle
        {
            LichessPuzzleId = Guid.NewGuid().ToString("N"),
            Fen = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
            Moves = "e2e4 e7e5",
            Rating = rating,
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
            WrongMoves = wrongMoves,
            UsedHint = usedHint,
            Seconds = seconds,
            Score = 500m,
            CountryCode = "TR"
        };

        var difficultyBonus =
            ProfileProgression.DifficultyBonus(rating);

        var progress = new ProfileProgress
        {
            UserId = userId,
            PuzzleAttempt = attempt,
            Kind = kind,
            PlayedOn = playedOn,
            CreatedAtUtc = completedAtUtc,
            DifficultyBonus = difficultyBonus,
            WrongMoves = wrongMoves,
            UsedHint = usedHint,
            Xp = ProfileProgression.AwardXp(
                difficultyBonus,
                wrongMoves,
                usedHint)
        };

        context.Puzzles.Add(puzzle);
        context.PuzzleAttempts.Add(attempt);
        context.ProfileProgress.Add(progress);
    }

    private static async Task RecalculateStreakAsync(
        ApplicationDbContext context,
        int userId)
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

        await UserStreakService.UpdateAsync(
            context,
            userId,
            DateTime.UtcNow,
            CancellationToken.None);

        await transaction.CommitAsync();
    }

    private static async Task VerifyStreakRewardAsync(
        int days,
        int expectedReward)
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();

        var user = await CreateUserAsync(context);
        var today = UtcToday();

        for (var offset = days - 1; offset >= 0; offset--)
        {
            AddCompletion(
                context,
                user.Id,
                today.AddDays(-offset),
                "daily",
                1000,
                0,
                false,
                20);
        }

        await context.SaveChangesAsync();

        await RecalculateStreakAsync(context, user.Id);

        var profile = await ReadProfileAsync(context, user.Id);

        Assert.Equal(
            days * 150 + expectedReward,
            Number(profile, "xp"));

        Assert.Equal(days, Number(profile, "solved"));
        Assert.Equal(days, Number(profile, "dailySolved"));
        Assert.Equal(days, Number(profile, "currentStreak"));
        Assert.Equal(days, Number(profile, "bestStreak"));

        var streak = await context.UserStreaks
            .AsNoTracking()
            .SingleAsync(x => x.UserId == user.Id);

        Assert.Equal(
            expectedReward,
            UserStreakService.GetRewardXp(streak));
    }

    private sealed class QueryCaptureInterceptor
        : DbCommandInterceptor
    {
        public List<string> Commands { get; } = new();

        public override InterceptionResult<DbDataReader>
            ReaderExecuting(
                DbCommand command,
                CommandEventData eventData,
                InterceptionResult<DbDataReader> result)
        {
            Commands.Add(command.CommandText);

            return base.ReaderExecuting(
                command,
                eventData,
                result);
        }

        public override ValueTask<InterceptionResult<DbDataReader>>
            ReaderExecutingAsync(
                DbCommand command,
                CommandEventData eventData,
                InterceptionResult<DbDataReader> result,
                CancellationToken cancellationToken = default)
        {
            Commands.Add(command.CommandText);

            return base.ReaderExecutingAsync(
                command,
                eventData,
                result,
                cancellationToken);
        }
    }
}
