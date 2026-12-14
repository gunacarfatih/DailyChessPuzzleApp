using System.Collections.Immutable;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Models.Practice;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Services.Practice;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class PracticeGameEngineTests
{
    private readonly PracticeGameEngine _engine =
        new(new PuzzleMoveValidator(), new PracticeRules());

    private static PracticeSession CreateSession(
        int? userId = null)
    {
        var now = DateTime.UtcNow;

        return new PracticeSession
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            ClientId = userId.HasValue ? null : "guest-test",
            CurrentPuzzleId = 1,
            CurrentMoveIndex = 1,
            UsedPuzzleIds = [1],
            Status = PracticeSessionStatus.Active,
            StartedAtUtc = now,
            PuzzleStartedAtUtc = now,
            LastActivityAtUtc = now
        };
    }

    private static CachedPuzzle CreatePuzzle()
    {
        return new CachedPuzzle(
            1,
            "test-fen",
            ImmutableArray.Create(
                "e7e5",
                "g1f3",
                "b8c6",
                "f1b5"),
            1200,
            true);
    }

    [Fact]
    public void Wrong_move_does_not_advance_puzzle()
    {
        var session = CreateSession();

        var result = _engine.ApplyMove(
            session, CreatePuzzle(), "a2a3");

        Assert.False(result.IsCorrect);
        Assert.False(result.PuzzleSolved);
        Assert.Equal(1, session.CurrentMoveIndex);
        Assert.Equal(1, session.CurrentWrongMoves);
        Assert.Equal(1L, session.TotalWrongMoves);
    }

    [Fact]
    public void Wrong_moves_are_unlimited()
    {
        var session = CreateSession();
        var puzzle = CreatePuzzle();

        for (var i = 0; i < 100; i++)
        {
            _engine.ApplyMove(
                session, puzzle, "a2a3");
        }

        Assert.Equal(100, session.CurrentWrongMoves);
        Assert.Equal(100L, session.TotalWrongMoves);
        Assert.Equal(1, session.CurrentMoveIndex);
        Assert.Equal(
            PracticeSessionStatus.Active,
            session.Status);
    }

    [Fact]
    public void Correct_move_returns_opponent_move()
    {
        var session = CreateSession();

        var result = _engine.ApplyMove(
            session, CreatePuzzle(), "g1f3");

        Assert.True(result.IsCorrect);
        Assert.False(result.PuzzleSolved);
        Assert.Equal("b8c6", result.OpponentMove);
        Assert.Equal(3, session.CurrentMoveIndex);
        Assert.Equal(1, session.CurrentCorrectMoves);
    }

    [Fact]
    public void Last_correct_move_solves_puzzle()
    {
        var session = CreateSession();
        var puzzle = CreatePuzzle();

        _engine.ApplyMove(session, puzzle, "g1f3");

        var result = _engine.ApplyMove(
            session, puzzle, "f1b5");

        Assert.True(result.IsCorrect);
        Assert.True(result.PuzzleSolved);
        Assert.Null(result.OpponentMove);
        Assert.Equal(2, session.CurrentCorrectMoves);
        Assert.Equal(2L, session.TotalCorrectMoves);
    }

    [Fact]
    public void Hint_does_not_advance_puzzle()
    {
        var session = CreateSession();

        var hint = _engine.ApplyHint(
            session, CreatePuzzle());

        Assert.Equal("g1f3", hint);
        Assert.Equal(1, session.CurrentMoveIndex);
        Assert.Equal(1, session.CurrentHintCount);
    }

    [Fact]
    public void Repeated_hint_counts_only_once()
    {
        var session = CreateSession();
        var puzzle = CreatePuzzle();

        for (var i = 0; i < 10; i++)
            _engine.ApplyHint(session, puzzle);

        Assert.Equal(1, session.CurrentHintCount);
        Assert.Equal(1L, session.TotalHints);
        Assert.Single(session.HintedMoveIndices);
    }

    [Fact]
    public void New_move_allows_another_hint()
    {
        var session = CreateSession();
        var puzzle = CreatePuzzle();

        _engine.ApplyHint(session, puzzle);
        _engine.ApplyMove(session, puzzle, "g1f3");

        var hint = _engine.ApplyHint(session, puzzle);

        Assert.Equal("f1b5", hint);
        Assert.Equal(2, session.CurrentHintCount);
        Assert.Equal(2L, session.TotalHints);
    }

    [Fact]
    public void Reveal_returns_remaining_solution()
    {
        var session = CreateSession();

        var solution = _engine.RevealSolution(
            session, CreatePuzzle());

        Assert.Equal(
            new[] { "g1f3", "b8c6", "f1b5" },
            solution);
    }

    [Theory]
    [InlineData(0, 0, 1)]
    [InlineData(1, 0, 0)]
    [InlineData(0, 1, 0)]
    [InlineData(1, 1, 0)]
    public void Completion_tracks_perfect_solutions(
        int wrongMoves,
        int hints,
        int expectedPerfect)
    {
        var session = CreateSession();

        session.CurrentWrongMoves = wrongMoves;
        session.CurrentHintCount = hints;

        _engine.CompletePuzzle(
            session,
            PracticePuzzleOutcome.Solved,
            1200,
            "fork",
            DateTime.UtcNow);

        Assert.Equal(1, session.SolvedCount);
        Assert.Equal(expectedPerfect, session.PerfectCount);
    }

    [Fact]
    public void Skip_does_not_increase_solved_count()
    {
        var session = CreateSession();

        _engine.CompletePuzzle(
            session,
            PracticePuzzleOutcome.Skipped,
            1200,
            "fork",
            DateTime.UtcNow);

        Assert.Equal(1, session.SkippedCount);
        Assert.Equal(0, session.SolvedCount);
    }

    [Fact]
    public void Reveal_is_not_a_solved_puzzle()
    {
        var session = CreateSession();

        _engine.CompletePuzzle(
            session,
            PracticePuzzleOutcome.SolutionRevealed,
            1200,
            "fork",
            DateTime.UtcNow);

        Assert.Equal(1, session.RevealedCount);
        Assert.Equal(0, session.SolvedCount);
        Assert.Equal(0, session.PerfectCount);
    }

    [Fact]
    public void Registered_attempt_is_queued_for_persistence()
    {
        var session = CreateSession(42);

        session.CurrentWrongMoves = 2;
        session.CurrentCorrectMoves = 3;
        session.CurrentHintCount = 1;

        _engine.CompletePuzzle(
            session,
            PracticePuzzleOutcome.Solved,
            1200,
            "fork pin",
            DateTime.UtcNow);

        var attempt = Assert.Single(
            session.PendingAttempts);

        Assert.Equal(42, attempt.UserId);
        Assert.Equal(session.Id, attempt.SessionId);
        Assert.Equal(1, attempt.PuzzleId);
        Assert.Equal(1200, attempt.Rating);
        Assert.Equal("fork pin", attempt.Themes);
        Assert.Equal(2, attempt.WrongMoves);
        Assert.Equal(3, attempt.CorrectMoves);
        Assert.Equal(1, attempt.HintCount);
    }

    [Fact]
    public void Guest_attempt_is_not_persisted()
    {
        var session = CreateSession();

        _engine.CompletePuzzle(
            session,
            PracticePuzzleOutcome.Solved,
            1200,
            "fork",
            DateTime.UtcNow);

        Assert.Empty(session.PendingAttempts);
        Assert.Equal(1, session.SolvedCount);
    }

    [Fact]
    public void Duplicate_completion_is_rejected()
    {
        var session = CreateSession(42);

        _engine.CompletePuzzle(
            session,
            PracticePuzzleOutcome.Solved,
            1200,
            "fork",
            DateTime.UtcNow);

        Assert.Throws<InvalidOperationException>(() =>
            _engine.CompletePuzzle(
                session,
                PracticePuzzleOutcome.Solved,
                1200,
                "fork",
                DateTime.UtcNow));

        Assert.Equal(1, session.SolvedCount);
        Assert.Single(session.PendingAttempts);
    }
}