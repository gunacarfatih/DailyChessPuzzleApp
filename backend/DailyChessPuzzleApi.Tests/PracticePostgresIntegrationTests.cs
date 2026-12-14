using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Practice;
using DailyChessPuzzleApi.Services.Practice;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class PracticePostgresIntegrationTests
{
    private static async Task<int> SeedUserAsync(
        ApplicationDbContext context)
    {
        var suffix = Guid.NewGuid().ToString("N")[..12];

        var user = new User
        {
            Username = $"practice-{suffix}",
            FirstName = "Practice",
            LastName = "Test",
            Email = $"{suffix}@example.test",
            EmailVerified = true,
            CountryCode = "TR",
            CreatedAtUtc = DateTime.UtcNow
        };

        context.Users.Add(user);
        await context.SaveChangesAsync();

        return user.Id;
    }

    private static async Task<int> SeedPuzzleAsync(
        ApplicationDbContext context,
        int rating = 1400,
        string themes = "fork pin",
        bool active = true)
    {
        var puzzle = new Puzzle
        {
            LichessPuzzleId =
                Guid.NewGuid().ToString("N")[..5],
            Fen = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
            Moves = "e2e4 e7e5",
            Rating = rating,
            Themes = themes,
            IsActive = active
        };

        context.Puzzles.Add(puzzle);
        await context.SaveChangesAsync();

        return puzzle.Id;
    }

    private static PracticeSession CreateAttempt(
        int userId,
        int puzzleId,
        PracticePuzzleOutcome outcome =
            PracticePuzzleOutcome.Solved,
        string themes = "fork pin")
    {
        var now = DateTime.UtcNow;

        var session = new PracticeSession
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            CurrentPuzzleId = puzzleId,
            CurrentMoveIndex = 1,
            UsedPuzzleIds = [puzzleId],
            StartedAtUtc = now.AddSeconds(-30),
            PuzzleStartedAtUtc = now.AddSeconds(-30),
            LastActivityAtUtc = now
        };

        session.PendingAttempts.Add(new PracticeAttempt
        {
            Id = Guid.NewGuid(),
            SessionId = session.Id,
            UserId = userId,
            PuzzleId = puzzleId,
            Rating = 1400,
            Themes = themes,
            Outcome = outcome,
            CorrectMoves = outcome ==
                PracticePuzzleOutcome.Solved ? 1 : 0,
            WrongMoves = 0,
            HintCount = 0,
            DurationMilliseconds = 30000,
            StartedAtUtc = now.AddSeconds(-30),
            CompletedAtUtc = now
        });

        return session;
    }

    [PostgresFact]
    public async Task Attempt_is_persisted()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        var userId = await SeedUserAsync(context);
        var puzzleId = await SeedPuzzleAsync(context);

        var session = CreateAttempt(userId, puzzleId);

        await new PracticeAttemptWriter(context)
            .PersistAsync(session);

        var attempt = await context.PracticeAttempts
            .SingleAsync(x => x.SessionId == session.Id);

        Assert.Equal(userId, attempt.UserId);
        Assert.Equal(puzzleId, attempt.PuzzleId);
        Assert.Equal(30000L, attempt.DurationMilliseconds);
        Assert.Equal(
            PracticePuzzleOutcome.Solved, attempt.Outcome);
    }

    [PostgresFact]
    public async Task Duplicate_persistence_is_idempotent()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        var userId = await SeedUserAsync(context);
        var puzzleId = await SeedPuzzleAsync(context);

        var session = CreateAttempt(userId, puzzleId);

        var writer = new PracticeAttemptWriter(context);

        await writer.PersistAsync(session);
        await writer.PersistAsync(session);
        await writer.PersistAsync(session);

        Assert.Equal(
            1,
            await context.PracticeAttempts.CountAsync(
                x => x.SessionId == session.Id));
    }

    [PostgresFact]
    public async Task Same_puzzle_can_be_played_in_different_sessions()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        var userId = await SeedUserAsync(context);
        var puzzleId = await SeedPuzzleAsync(context);

        var writer = new PracticeAttemptWriter(context);

        await writer.PersistAsync(
            CreateAttempt(userId, puzzleId));

        await writer.PersistAsync(
            CreateAttempt(userId, puzzleId));

        Assert.Equal(
            2,
            await context.PracticeAttempts.CountAsync(
                x => x.UserId == userId));
    }

    [PostgresFact]
    public async Task Guest_attempt_is_not_persisted()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        var session = new PracticeSession
        {
            Id = Guid.NewGuid(),
            ClientId = "guest-test"
        };

        await new PracticeAttemptWriter(context)
            .PersistAsync(session);

        Assert.Empty(
            await context.PracticeAttempts.ToListAsync());
    }

    [PostgresFact]
    public async Task Invalid_attempt_owner_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        var userId = await SeedUserAsync(context);
        var puzzleId = await SeedPuzzleAsync(context);

        var session = CreateAttempt(userId, puzzleId);
        session.PendingAttempts[0].UserId = userId + 1;

        await Assert.ThrowsAsync<InvalidOperationException>(
            () => new PracticeAttemptWriter(context)
                .PersistAsync(session));
    }

    [PostgresFact]
    public async Task Deleted_user_cannot_receive_recovered_attempt()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        var userId = await SeedUserAsync(context);
        var puzzleId = await SeedPuzzleAsync(context);

        var session = CreateAttempt(userId, puzzleId);

        var user = await context.Users
            .SingleAsync(x => x.Id == userId);

        context.Users.Remove(user);
        await context.SaveChangesAsync();

        await new PracticeAttemptWriter(context)
            .PersistAsync(session);

        Assert.False(
            await context.PracticeAttempts.AnyAsync(
                x => x.UserId == userId));
    }

    [PostgresFact]
    public async Task Deleting_user_cascades_practice_attempts()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        var userId = await SeedUserAsync(context);
        var puzzleId = await SeedPuzzleAsync(context);

        await new PracticeAttemptWriter(context)
            .PersistAsync(CreateAttempt(userId, puzzleId));

        var user = await context.Users
            .SingleAsync(x => x.Id == userId);

        context.Users.Remove(user);
        await context.SaveChangesAsync();

        Assert.False(
            await context.PracticeAttempts.AnyAsync(
                x => x.UserId == userId));
    }

    [PostgresFact]
    public async Task Selector_respects_difficulty()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        var expected = await SeedPuzzleAsync(
            context, 1400);

        await SeedPuzzleAsync(context, 2500);

        var selector = new PracticePuzzleSelector(
            context, new PracticeRules());

        var result = await selector.SelectNextAsync(
            PracticeDifficulty.Easy,
            [],
            [],
            DateOnly.FromDateTime(DateTime.UtcNow));

        Assert.Equal(expected, result);
    }

    [PostgresFact]
    public async Task Selector_excludes_inactive_puzzles()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        await SeedPuzzleAsync(
            context, active: false);

        var selector = new PracticePuzzleSelector(
            context, new PracticeRules());

        Assert.Null(await selector.SelectNextAsync(
            null, [], [],
            DateOnly.FromDateTime(DateTime.UtcNow)));
    }

    [PostgresFact]
    public async Task Selector_excludes_previously_used_puzzles()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        var used = await SeedPuzzleAsync(context);
        var expected = await SeedPuzzleAsync(context);

        var selector = new PracticePuzzleSelector(
            context, new PracticeRules());

        var result = await selector.SelectNextAsync(
            null, [], [used],
            DateOnly.FromDateTime(DateTime.UtcNow));

        Assert.Equal(expected, result);
    }

    [PostgresFact]
    public async Task Selector_requires_all_selected_themes()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        await SeedPuzzleAsync(context, themes: "fork");
        await SeedPuzzleAsync(context, themes: "pin");

        var expected = await SeedPuzzleAsync(
            context, themes: "fork pin");

        var selector = new PracticePuzzleSelector(
            context, new PracticeRules());

        var result = await selector.SelectNextAsync(
            null, ["fork", "pin"], [],
            DateOnly.FromDateTime(DateTime.UtcNow));

        Assert.Equal(expected, result);
    }

    [PostgresFact]
    public async Task Selector_matches_exact_theme_tokens()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        await SeedPuzzleAsync(
            context, themes: "mateIn10");

        var expected = await SeedPuzzleAsync(
            context, themes: "mateIn1");

        var selector = new PracticePuzzleSelector(
            context, new PracticeRules());

        var result = await selector.SelectNextAsync(
            null, ["mateIn1"], [],
            DateOnly.FromDateTime(DateTime.UtcNow));

        Assert.Equal(expected, result);
    }

    [PostgresFact]
    public async Task History_is_isolated_by_user()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        var first = await SeedUserAsync(context);
        var second = await SeedUserAsync(context);
        var puzzleId = await SeedPuzzleAsync(context);

        var writer = new PracticeAttemptWriter(context);

        var expected = CreateAttempt(first, puzzleId);

        await writer.PersistAsync(expected);
        await writer.PersistAsync(
            CreateAttempt(second, puzzleId));

        var history = await new PracticeHistoryService(context)
            .GetAsync(first);

        Assert.Equal(1, history.TotalCount);

        Assert.Equal(
            expected.Id,
            Assert.Single(history.Items).SessionId);
    }

    [PostgresFact]
    public async Task History_supports_pagination()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        var userId = await SeedUserAsync(context);
        var puzzleId = await SeedPuzzleAsync(context);

        var writer = new PracticeAttemptWriter(context);

        for (var i = 0; i < 5; i++)
        {
            await writer.PersistAsync(
                CreateAttempt(userId, puzzleId));
        }

        var service = new PracticeHistoryService(context);

        var first = await service.GetAsync(userId, 1, 2);
        var second = await service.GetAsync(userId, 2, 2);
        var third = await service.GetAsync(userId, 3, 2);

        Assert.Equal(5, first.TotalCount);
        Assert.Equal(2, first.Items.Count);
        Assert.Equal(2, second.Items.Count);
        Assert.Single(third.Items);

        Assert.True(first.HasNextPage);
        Assert.True(second.HasNextPage);
        Assert.False(third.HasNextPage);

        Assert.Equal(
            5,
            first.Items.Concat(second.Items)
                .Concat(third.Items)
                .Select(x => x.AttemptId)
                .Distinct()
                .Count());
    }

    [PostgresFact]
    public async Task History_filters_by_outcome()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        var userId = await SeedUserAsync(context);
        var puzzleId = await SeedPuzzleAsync(context);

        var writer = new PracticeAttemptWriter(context);

        await writer.PersistAsync(
            CreateAttempt(userId, puzzleId));

        await writer.PersistAsync(
            CreateAttempt(
                userId, puzzleId,
                PracticePuzzleOutcome.Skipped));

        var result = await new PracticeHistoryService(context)
            .GetAsync(
                userId,
                outcome: PracticePuzzleOutcome.Skipped);

        Assert.Equal(1, result.TotalCount);

        Assert.Equal(
            PracticePuzzleOutcome.Skipped,
            Assert.Single(result.Items).Outcome);
    }

    [PostgresFact]
    public async Task Theme_statistics_count_each_theme()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        var userId = await SeedUserAsync(context);
        var puzzleId = await SeedPuzzleAsync(context);

        var writer = new PracticeAttemptWriter(context);

        await writer.PersistAsync(
            CreateAttempt(userId, puzzleId));

        await writer.PersistAsync(
            CreateAttempt(
                userId, puzzleId,
                PracticePuzzleOutcome.Skipped,
                "fork"));

        var result =
            await new PracticeThemeStatisticsService(context)
                .GetAsync(userId);

        var fork = Assert.Single(
            result.Where(x => x.Theme == "fork"));

        var pin = Assert.Single(
            result.Where(x => x.Theme == "pin"));

        Assert.Equal(2, fork.Attempts);
        Assert.Equal(1, fork.Solved);
        Assert.Equal(50d, fork.SolveRate);

        Assert.Equal(1, pin.Attempts);
        Assert.Equal(1, pin.Solved);
        Assert.Equal(100d, pin.SolveRate);
    }

    [PostgresFact]
    public async Task Theme_insights_require_sufficient_data()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        var userId = await SeedUserAsync(context);
        var puzzleId = await SeedPuzzleAsync(context);

        await new PracticeAttemptWriter(context)
            .PersistAsync(CreateAttempt(userId, puzzleId));

        var service = new PracticeThemeInsightsService(
            new PracticeThemeStatisticsService(context));

        var result = await service.GetAsync(userId);

        Assert.False(result.HasSufficientData);
        Assert.Empty(result.StrongestThemes);
        Assert.Empty(result.WeakestThemes);
    }
}