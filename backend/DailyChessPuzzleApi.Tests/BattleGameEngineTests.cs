using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BattleGameEngineTests
{
    private readonly BattleGameEngine engine =
        new(
            new BattleScoringService(
                Options.Create(new BattleSettings())),
            new PuzzleMoveValidator());

    private static CachedPuzzle Puzzle()
    {
        return new CachedPuzzle(
            101,
            "test-fen",
            ["e7e5", "g1f3"],
            800,
            true);
    }

    [Theory]
    [InlineData(1)]
    [InlineData(2)]
    public void Both_players_receive_same_first_puzzle(int userId)
    {
        var session = BattleTestSessions.Create();

        var player = engine.GetPlayer(session, userId);
        var puzzle = engine.GetCurrentPuzzle(session, player);

        Assert.Equal(101, puzzle.PuzzleId);
        Assert.Equal(800, puzzle.Rating);
    }

    [Fact]
    public void Correct_move_solves_single_move_puzzle()
    {
        var session = BattleTestSessions.Create();

        var result = engine.ApplyMove(
            session, 1, Puzzle(), "g1f3",
            BattleTestSessions.Start.AddSeconds(1));

        Assert.True(result.IsCorrect);
        Assert.True(result.PuzzleSolved);
        Assert.Equal(100m, session.PlayerA.Score);
        Assert.Equal(1, session.PlayerA.SolvedCount);
        Assert.Equal(1, session.PlayerA.CorrectMoves);
        Assert.Equal(1, session.PlayerA.PuzzlePosition);
    }

    [Fact]
    public void Wrong_move_preserves_puzzle_and_move_index()
    {
        var session = BattleTestSessions.Create();

        var result = engine.ApplyMove(
            session, 1, Puzzle(), "g1h3",
            BattleTestSessions.Start.AddSeconds(1));

        Assert.False(result.IsCorrect);
        Assert.False(result.PuzzleSolved);
        Assert.Equal(0m, session.PlayerA.Score);
        Assert.Equal(1, session.PlayerA.WrongMoves);
        Assert.Equal(1, session.PlayerA.CurrentPuzzleWrongMoves);
        Assert.Equal(0, session.PlayerA.PuzzlePosition);
        Assert.Equal(1, session.PlayerA.CurrentMoveIndex);
    }

    [Fact]
    public void Correct_move_after_wrong_move_awards_reduced_score()
    {
        var session = BattleTestSessions.Create();

        engine.ApplyMove(
            session, 1, Puzzle(), "g1h3",
            BattleTestSessions.Start.AddSeconds(1));

        engine.ApplyMove(
            session, 1, Puzzle(), "g1f3",
            BattleTestSessions.Start.AddSeconds(2));

        Assert.Equal(75m, session.PlayerA.Score);
        Assert.Equal(1, session.PlayerA.WrongMoves);
        Assert.Equal(0, session.PlayerA.CurrentPuzzleWrongMoves);
    }

    [Fact]
    public void Multiple_wrong_moves_do_not_end_match()
    {
        var session = BattleTestSessions.Create();

        for (var i = 1; i <= 20; i++)
        {
            engine.ApplyMove(
                session, 1, Puzzle(), "g1h3",
                BattleTestSessions.Start.AddSeconds(i));
        }

        Assert.Equal(20, session.PlayerA.WrongMoves);
        Assert.Equal(BattleMatchStatus.Active, session.Status);
        Assert.Equal(0, session.PlayerA.PuzzlePosition);
    }

    [Fact]
    public void Skip_deducts_half_base_score()
    {
        var session = BattleTestSessions.Create();

        var penalty = engine.ApplySkip(
            session, 1, BattleTestSessions.Start.AddSeconds(1));

        Assert.Equal(50m, penalty);
        Assert.Equal(-50m, session.PlayerA.Score);
        Assert.Equal(1, session.PlayerA.SkippedCount);
        Assert.Equal(1, session.PlayerA.PuzzlePosition);
        Assert.Equal(0, session.PlayerA.SolvedCount);
    }

    [Fact]
    public void Player_action_does_not_advance_opponent()
    {
        var session = BattleTestSessions.Create();

        engine.ApplyMove(
            session, 1, Puzzle(), "g1f3",
            BattleTestSessions.Start.AddSeconds(1));

        Assert.Equal(0, session.PlayerB.PuzzlePosition);
        Assert.Equal(0m, session.PlayerB.Score);
        Assert.Equal(0, session.PlayerB.CorrectMoves);
    }

    [Theory]
    [InlineData(1, 2)]
    [InlineData(2, 1)]
    public void Forfeit_awards_win_to_opponent(
        int userId, int winner)
    {
        var session = BattleTestSessions.Create();

        engine.ApplyForfeit(
            session, userId,
            BattleTestSessions.Start.AddSeconds(1));

        Assert.Equal(BattleMatchStatus.Completed, session.Status);
        Assert.Equal(winner, session.WinnerUserId);
        Assert.Equal(BattleCompletionReason.PlayerForfeit,
            session.CompletionReason);
        Assert.True(engine.GetPlayer(session, userId).IsForfeited);
    }

    [Fact]
    public void Move_at_deadline_is_rejected()
    {
        var session = BattleTestSessions.Create();

        Assert.Throws<InvalidOperationException>(
            () => engine.ApplyMove(
                session, 1, Puzzle(), "g1f3",
                session.DeadlineUtc!.Value));
    }

    [Fact]
    public void Unknown_user_is_rejected()
    {
        var session = BattleTestSessions.Create();

        Assert.Throws<InvalidOperationException>(
            () => engine.GetPlayer(session, 999));
    }
}