using DailyChessPuzzleApi.Models.Practice;
using DailyChessPuzzleApi.Services.Practice;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class PracticeRulesTests
{
    private readonly PracticeRules _rules = new();

    [Theory]
    [InlineData(null, 800, 3200)]
    [InlineData(PracticeDifficulty.Beginner, 800, 1199)]
    [InlineData(PracticeDifficulty.Easy, 1200, 1599)]
    [InlineData(PracticeDifficulty.Intermediate, 1600, 1999)]
    [InlineData(PracticeDifficulty.Hard, 2000, 2399)]
    [InlineData(PracticeDifficulty.Expert, 2400, 2799)]
    [InlineData(PracticeDifficulty.Master, 2800, 3200)]
    public void Difficulty_has_expected_rating_band(
        PracticeDifficulty? difficulty,
        int minimum,
        int maximum)
    {
        var band = _rules.GetRatingBand(difficulty);

        Assert.Equal(minimum, band.MinimumRating);
        Assert.Equal(maximum, band.MaximumRating);
    }

    [Theory]
    [InlineData(0)]
    [InlineData(-1)]
    [InlineData(7)]
    [InlineData(100)]
    public void Invalid_difficulty_is_rejected(int value)
    {
        Assert.Throws<ArgumentOutOfRangeException>(
            () => _rules.GetRatingBand(
                (PracticeDifficulty)value));
    }

    [Theory]
    [InlineData(PracticePuzzleOutcome.Solved, 0, 0, true)]
    [InlineData(PracticePuzzleOutcome.Solved, 1, 0, false)]
    [InlineData(PracticePuzzleOutcome.Solved, 0, 1, false)]
    [InlineData(PracticePuzzleOutcome.Solved, 1, 1, false)]
    [InlineData(PracticePuzzleOutcome.Skipped, 0, 0, false)]
    [InlineData(PracticePuzzleOutcome.SolutionRevealed, 0, 0, false)]
    public void Perfect_requires_clean_solution(
        PracticePuzzleOutcome outcome,
        int wrongMoves,
        int hints,
        bool expected)
    {
        Assert.Equal(
            expected,
            _rules.IsPerfect(outcome, wrongMoves, hints));
    }

    [Fact]
    public void Active_puzzle_allows_hint()
    {
        var session = new PracticeSession
        {
            Status = PracticeSessionStatus.Active,
            CurrentMoveIndex = 1
        };

        Assert.True(_rules.CanUseHint(session));
    }

    [Fact]
    public void Same_move_cannot_count_hint_twice()
    {
        var session = new PracticeSession
        {
            Status = PracticeSessionStatus.Active,
            CurrentMoveIndex = 1,
            HintedMoveIndices = [1]
        };

        Assert.False(_rules.CanUseHint(session));
    }

    [Fact]
    public void Next_move_allows_new_hint()
    {
        var session = new PracticeSession
        {
            Status = PracticeSessionStatus.Active,
            CurrentMoveIndex = 3,
            HintedMoveIndices = [1]
        };

        Assert.True(_rules.CanUseHint(session));
    }

    [Theory]
    [InlineData(PracticeSessionStatus.Completed)]
    [InlineData(PracticeSessionStatus.Abandoned)]
    [InlineData(PracticeSessionStatus.PoolExhausted)]
    public void Inactive_session_disallows_hint(
        PracticeSessionStatus status)
    {
        var session = new PracticeSession
        {
            Status = status,
            CurrentMoveIndex = 1
        };

        Assert.False(_rules.CanUseHint(session));
    }

    [Theory]
    [InlineData(PracticePuzzleOutcome.Solved)]
    [InlineData(PracticePuzzleOutcome.Skipped)]
    [InlineData(PracticePuzzleOutcome.SolutionRevealed)]
    public void Completed_puzzle_disallows_hint(
        PracticePuzzleOutcome outcome)
    {
        var session = new PracticeSession
        {
            Status = PracticeSessionStatus.Active,
            CurrentOutcome = outcome,
            CurrentMoveIndex = 1
        };

        Assert.False(_rules.CanUseHint(session));
    }
}