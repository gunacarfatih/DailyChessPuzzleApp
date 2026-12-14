using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Battle;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BattleCompletionTests
{
    private readonly BattleCompletionService completion =
        new(new BattleOutcomeResolver());

    [Theory]
    [InlineData(180)]
    [InlineData(300)]
    public void Match_remains_active_before_deadline(int duration)
    {
        var session = BattleTestSessions.Create(duration);

        Assert.False(completion.TryComplete(
            session, session.DeadlineUtc!.Value.AddMilliseconds(-1)));

        Assert.Equal(BattleMatchStatus.Active, session.Status);
        Assert.Null(session.CompletedAtUtc);
    }

    [Theory]
    [InlineData(180, 0)]
    [InlineData(180, 1)]
    [InlineData(300, 0)]
    [InlineData(300, 30)]
    public void Expired_match_uses_original_deadline(
        int duration, int delay)
    {
        var session = BattleTestSessions.Create(duration);
        session.PlayerA.Score = 100;

        Assert.True(completion.TryComplete(
            session, session.DeadlineUtc!.Value.AddSeconds(delay)));

        Assert.Equal(BattleMatchStatus.Completed, session.Status);
        Assert.Equal(BattleCompletionReason.TimeExpired,
            session.CompletionReason);
        Assert.Equal(session.DeadlineUtc, session.CompletedAtUtc);
        Assert.Equal(1, session.WinnerUserId);
    }

    [Theory]
    [InlineData(100, 50, 1)]
    [InlineData(50, 100, 2)]
    [InlineData(100, 100, null)]
    [InlineData(-50, -100, 1)]
    [InlineData(-100, -50, 2)]
    public void Deadline_result_uses_final_scores(
        int first, int second, int? winner)
    {
        var session = BattleTestSessions.Create();

        session.PlayerA.Score = first;
        session.PlayerB.Score = second;

        Assert.True(completion.TryComplete(
            session, session.DeadlineUtc!.Value));

        Assert.Equal(winner, session.WinnerUserId);
    }

    [Theory]
    [InlineData(BattleMatchStatus.Waiting)]
    [InlineData(BattleMatchStatus.Completed)]
    [InlineData(BattleMatchStatus.Cancelled)]
    public void Nonactive_match_is_not_completed_again(
        BattleMatchStatus status)
    {
        var session = BattleTestSessions.Create();
        session.Status = status;

        Assert.False(completion.TryComplete(
            session, session.DeadlineUtc!.Value));

        Assert.Equal(status, session.Status);
    }

    [Fact]
    public void Both_disconnected_players_cancel_match()
    {
        var session = BattleTestSessions.Create();

        session.PlayerA.IsConnected = false;
        session.PlayerB.IsConnected = false;
        session.PlayerA.Score = 1000;

        Assert.True(completion.TryComplete(
            session, BattleTestSessions.Start.AddSeconds(20)));

        Assert.Equal(BattleMatchStatus.Cancelled, session.Status);
        Assert.Equal(BattleCompletionReason.BothDisconnected,
            session.CompletionReason);
        Assert.Null(session.WinnerUserId);
    }

    [Theory]
    [InlineData(1, 2)]
    [InlineData(2, 1)]
    public void Expired_reconnect_grace_causes_forfeit(
        int disconnectedUser, int winner)
    {
        var session = BattleTestSessions.Create();

        var player = disconnectedUser == 1
            ? session.PlayerA : session.PlayerB;

        player.IsConnected = false;
        player.Score = 1000;
        player.DisconnectedAtUtc =
            BattleTestSessions.Start.AddSeconds(10);

        player.ReconnectDeadlineUtc =
            BattleTestSessions.Start.AddSeconds(40);

        Assert.True(completion.TryComplete(
            session, BattleTestSessions.Start.AddSeconds(45)));

        Assert.True(player.IsForfeited);
        Assert.Equal(winner, session.WinnerUserId);
        Assert.Equal(BattleMatchStatus.Completed, session.Status);
        Assert.Equal(BattleCompletionReason.ReconnectTimeout,
            session.CompletionReason);
        Assert.Equal(player.ReconnectDeadlineUtc,
            session.CompletedAtUtc);
    }

    [Fact]
    public void Disconnected_player_can_return_during_grace()
    {
        var session = BattleTestSessions.Create();

        session.PlayerA.IsConnected = false;
        session.PlayerA.ReconnectDeadlineUtc =
            BattleTestSessions.Start.AddSeconds(40);

        Assert.False(completion.TryComplete(
            session, BattleTestSessions.Start.AddSeconds(39)));

        Assert.Equal(BattleMatchStatus.Active, session.Status);
    }

    [Fact]
    public void Match_deadline_has_priority_over_later_grace_deadline()
    {
        var session = BattleTestSessions.Create();

        session.PlayerA.IsConnected = false;
        session.PlayerA.Score = 200;
        session.PlayerA.ReconnectDeadlineUtc =
            session.DeadlineUtc!.Value.AddSeconds(20);

        Assert.True(completion.TryComplete(
            session, session.DeadlineUtc.Value.AddSeconds(30)));

        Assert.Equal(BattleCompletionReason.TimeExpired,
            session.CompletionReason);
        Assert.Equal(1, session.WinnerUserId);
        Assert.False(session.PlayerA.IsForfeited);
    }

    [Fact]
    public void Exhausted_sequence_completes_match()
    {
        var session = BattleTestSessions.Create();

        session.PlayerA.IsPuzzleSequenceExhausted = true;
        session.PlayerB.IsPuzzleSequenceExhausted = true;

        session.PlayerA.PuzzlePosition = session.Puzzles.Count;
        session.PlayerB.PuzzlePosition = session.Puzzles.Count;

        var now = BattleTestSessions.Start.AddSeconds(30);

        Assert.True(completion.TryComplete(session, now));
        Assert.Equal(BattleCompletionReason.PuzzlePoolExhausted,
            session.CompletionReason);
        Assert.Equal(now, session.CompletedAtUtc);
    }

    [Fact]
    public void One_exhausted_player_does_not_end_match()
    {
        var session = BattleTestSessions.Create();

        session.PlayerA.IsPuzzleSequenceExhausted = true;
        session.PlayerA.PuzzlePosition = session.Puzzles.Count;

        Assert.False(completion.TryComplete(
            session, BattleTestSessions.Start.AddSeconds(30)));
    }

    [Theory]
    [InlineData(BattleCompletionReason.ServerFailure)]
    [InlineData(BattleCompletionReason.BothDisconnected)]
    public void Valid_cancellation_clears_winner(
        BattleCompletionReason reason)
    {
        var session = BattleTestSessions.Create();
        session.WinnerUserId = 1;

        var now = BattleTestSessions.Start.AddSeconds(20);

        completion.Cancel(session, reason, now);

        Assert.Equal(BattleMatchStatus.Cancelled, session.Status);
        Assert.Equal(reason, session.CompletionReason);
        Assert.Equal(now, session.CompletedAtUtc);
        Assert.Null(session.WinnerUserId);
    }

    [Theory]
    [InlineData(BattleCompletionReason.TimeExpired)]
    [InlineData(BattleCompletionReason.PlayerForfeit)]
    [InlineData(BattleCompletionReason.ReconnectTimeout)]
    [InlineData(BattleCompletionReason.PuzzlePoolExhausted)]
    public void Invalid_cancellation_reason_is_rejected(
        BattleCompletionReason reason)
    {
        var session = BattleTestSessions.Create();

        Assert.Throws<ArgumentOutOfRangeException>(
            () => completion.Cancel(
                session, reason, BattleTestSessions.Start));
    }

    [Fact]
    public void Completed_result_cannot_be_cancelled_again()
    {
        var session = BattleTestSessions.Create();

        session.PlayerA.Score = 100;
        completion.TryComplete(
            session, session.DeadlineUtc!.Value);

        completion.Cancel(
            session,
            BattleCompletionReason.ServerFailure,
            session.DeadlineUtc.Value.AddSeconds(5));

        Assert.Equal(BattleMatchStatus.Completed, session.Status);
        Assert.Equal(1, session.WinnerUserId);
        Assert.Equal(BattleCompletionReason.TimeExpired,
            session.CompletionReason);
    }
}