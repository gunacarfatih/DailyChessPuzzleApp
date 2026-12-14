using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Practice;
using DailyChessPuzzleApi.Services.Practice;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class PracticeStatisticsIntegrationTests
{
    [PostgresFact]
    public async Task Empty_history_returns_zero_statistics()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        var result =
            await new PracticeStatisticsService(context)
                .GetAsync(999999);

        Assert.Equal(0, result.TotalAttempts);
        Assert.Equal(0, result.SolvedCount);
        Assert.Equal(0, result.PerfectCount);
        Assert.Equal(0, result.SkippedCount);
        Assert.Equal(0, result.RevealedCount);
        Assert.Equal(0d, result.Accuracy);
        Assert.Equal(0d, result.SolveRate);
    }

    [PostgresFact]
    public async Task Statistics_aggregate_attempts_correctly()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context =
            database.CreateContext();

        var user = new User
        {
            Username = "practice-stats",
            FirstName = "Practice",
            LastName = "Stats",
            Email = "practice-stats@example.test",
            EmailVerified = true,
            CountryCode = "TR",
            CreatedAtUtc = DateTime.UtcNow
        };

        var puzzle = new Puzzle
        {
            LichessPuzzleId = "ps001",
            Fen = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
            Moves = "e2e4 e7e5",
            Rating = 1400,
            Themes = "fork",
            IsActive = true
        };

        context.Users.Add(user);
        context.Puzzles.Add(puzzle);

        await context.SaveChangesAsync();

        var now = DateTime.UtcNow;

        void Add(
            PracticePuzzleOutcome outcome,
            int correct,
            int wrong,
            int hints,
            long milliseconds)
        {
            context.PracticeAttempts.Add(
                new PracticeAttempt
                {
                    Id = Guid.NewGuid(),
                    SessionId = Guid.NewGuid(),
                    UserId = user.Id,
                    PuzzleId = puzzle.Id,
                    Rating = 1400,
                    Themes = "fork",
                    Outcome = outcome,
                    CorrectMoves = correct,
                    WrongMoves = wrong,
                    HintCount = hints,
                    DurationMilliseconds = milliseconds,
                    StartedAtUtc =
                        now.AddMilliseconds(-milliseconds),
                    CompletedAtUtc = now
                });
        }

        Add(PracticePuzzleOutcome.Solved, 2, 0, 0, 10000);
        Add(PracticePuzzleOutcome.Solved, 2, 2, 1, 30000);
        Add(PracticePuzzleOutcome.Skipped, 0, 1, 0, 5000);
        Add(PracticePuzzleOutcome.SolutionRevealed, 0, 0, 0, 15000);

        await context.SaveChangesAsync();

        var result =
            await new PracticeStatisticsService(context)
                .GetAsync(user.Id);

        Assert.Equal(4, result.TotalAttempts);
        Assert.Equal(2, result.SolvedCount);
        Assert.Equal(1, result.PerfectCount);
        Assert.Equal(1, result.SkippedCount);
        Assert.Equal(1, result.RevealedCount);
        Assert.Equal(4L, result.CorrectMoves);
        Assert.Equal(3L, result.WrongMoves);
        Assert.Equal(1L, result.HintCount);
        Assert.Equal(57.14d, result.Accuracy);
        Assert.Equal(50d, result.SolveRate);
        Assert.Equal(20d, result.AverageSolveSeconds);
        Assert.Equal(60d, result.TotalPracticeSeconds);
    }
}