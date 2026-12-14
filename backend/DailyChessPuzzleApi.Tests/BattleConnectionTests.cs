using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BattleConnectionTests
{
    private static BattleConnectionService CreateService()
    {
        var options = Options.Create(new BattleSettings());

        var engine = new BattleGameEngine(
            new BattleScoringService(options),
            new PuzzleMoveValidator());

        return new BattleConnectionService(engine, options);
    }

    [Theory]
    [InlineData(1)]
    [InlineData(2)]
    public void Disconnect_starts_thirty_second_grace(int userId)
    {
        var service = CreateService();
        var session = BattleTestSessions.Create();

        var now = BattleTestSessions.Start.AddSeconds(10);
        var player = userId == 1
            ? session.PlayerA : session.PlayerB;

        Assert.True(service.Disconnect(session, userId, now));
        Assert.False(player.IsConnected);
        Assert.Equal(now, player.DisconnectedAtUtc);
        Assert.Equal(now.AddSeconds(30), player.ReconnectDeadlineUtc);
    }

    [Fact]
    public void Repeated_disconnect_does_not_extend_grace()
    {
        var service = CreateService();
        var session = BattleTestSessions.Create();

        var now = BattleTestSessions.Start.AddSeconds(10);

        Assert.True(service.Disconnect(session, 1, now));

        Assert.False(service.Disconnect(
            session, 1, now.AddSeconds(15)));

        Assert.Equal(now.AddSeconds(30),
            session.PlayerA.ReconnectDeadlineUtc);
    }

    [Theory]
    [InlineData(0)]
    [InlineData(1)]
    [InlineData(15)]
    [InlineData(29)]
    public void Reconnect_before_grace_deadline_succeeds(int delay)
    {
        var service = CreateService();
        var session = BattleTestSessions.Create();

        var now = BattleTestSessions.Start.AddSeconds(10);

        service.Disconnect(session, 1, now);

        Assert.True(service.Reconnect(
            session, 1, now.AddSeconds(delay)));

        Assert.True(session.PlayerA.IsConnected);
        Assert.Null(session.PlayerA.DisconnectedAtUtc);
        Assert.Null(session.PlayerA.ReconnectDeadlineUtc);
    }

    [Theory]
    [InlineData(30)]
    [InlineData(31)]
    [InlineData(60)]
    public void Reconnect_at_or_after_grace_deadline_fails(int delay)
    {
        var service = CreateService();
        var session = BattleTestSessions.Create();

        var now = BattleTestSessions.Start.AddSeconds(10);

        service.Disconnect(session, 1, now);

        Assert.False(service.Reconnect(
            session, 1, now.AddSeconds(delay)));

        Assert.False(session.PlayerA.IsConnected);
    }

    [Theory]
    [InlineData(180)]
    [InlineData(300)]
    public void Disconnect_and_reconnect_never_extend_match(int duration)
    {
        var service = CreateService();
        var session = BattleTestSessions.Create(duration);

        var deadline = session.DeadlineUtc;
        var now = BattleTestSessions.Start.AddSeconds(10);

        service.Disconnect(session, 1, now);
        service.Reconnect(session, 1, now.AddSeconds(20));

        Assert.Equal(deadline, session.DeadlineUtc);
        Assert.Equal(BattleTestSessions.Start, session.StartedAtUtc);
    }

    [Fact]
    public void Reconnect_after_match_deadline_is_rejected()
    {
        var service = CreateService();
        var session = BattleTestSessions.Create();

        service.Disconnect(
            session, 1,
            session.DeadlineUtc!.Value.AddSeconds(-5));

        Assert.False(service.Reconnect(
            session, 1, session.DeadlineUtc.Value));
    }

    [Fact]
    public void Forfeited_player_cannot_reconnect()
    {
        var service = CreateService();
        var session = BattleTestSessions.Create();

        var now = BattleTestSessions.Start.AddSeconds(10);

        service.Disconnect(session, 1, now);
        session.PlayerA.IsForfeited = true;

        Assert.False(service.Reconnect(
            session, 1, now.AddSeconds(1)));
    }

    [Theory]
    [InlineData(BattleMatchStatus.Waiting)]
    [InlineData(BattleMatchStatus.Completed)]
    [InlineData(BattleMatchStatus.Cancelled)]
    public void Disconnect_does_not_modify_nonactive_match(
        BattleMatchStatus status)
    {
        var service = CreateService();
        var session = BattleTestSessions.Create();

        session.Status = status;

        Assert.False(service.Disconnect(
            session, 1, BattleTestSessions.Start));

        Assert.True(session.PlayerA.IsConnected);
    }

    [Fact]
    public void Connected_player_does_not_need_reconnect()
    {
        var service = CreateService();
        var session = BattleTestSessions.Create();

        Assert.False(service.Reconnect(
            session, 1, BattleTestSessions.Start));
    }

    [Fact]
    public void Disconnect_does_not_modify_opponent()
    {
        var service = CreateService();
        var session = BattleTestSessions.Create();

        service.Disconnect(
            session, 1, BattleTestSessions.Start);

        Assert.True(session.PlayerB.IsConnected);
        Assert.Null(session.PlayerB.ReconnectDeadlineUtc);
    }

    [Fact]
    public void Unknown_player_cannot_disconnect_match()
    {
        var service = CreateService();
        var session = BattleTestSessions.Create();

        Assert.Throws<InvalidOperationException>(
            () => service.Disconnect(
                session, 999, BattleTestSessions.Start));
    }
}