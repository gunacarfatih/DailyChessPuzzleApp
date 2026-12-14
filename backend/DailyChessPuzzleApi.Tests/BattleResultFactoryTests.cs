using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BattleResultFactoryTests
{
    private readonly BattleResultFactory factory =
        new(new BattleEloService(
            Options.Create(new BattleSettings())));

    private static BattleSession CreateSession(
        BattleMatchType type,
        BattleMatchStatus status,
        int? winner)
    {
        return new BattleSession
        {
            Id = Guid.NewGuid(),
            Type = type,
            Status = status,
            DurationSeconds = 180,
            WinnerUserId = winner,
            CompletedAtUtc = DateTime.UtcNow,
            PlayerA = new BattlePlayerState
            {
                UserId = 1,
                RatingAtStart = 1200,
                Score = 350.25m,
                SolvedCount = 4,
                SkippedCount = 2,
                WrongMoves = 3,
                CorrectMoves = 8
            },
            PlayerB = new BattlePlayerState
            {
                UserId = 2,
                RatingAtStart = 1200,
                Score = 200m
            }
        };
    }

    [Theory]
    [InlineData(BattleMatchType.Ranked, 1, 16)]
    [InlineData(BattleMatchType.Ranked, 2, -16)]
    [InlineData(BattleMatchType.Ranked, null, 0)]
    [InlineData(BattleMatchType.RankedFriendly, 1, 8)]
    [InlineData(BattleMatchType.RankedFriendly, 2, -8)]
    [InlineData(BattleMatchType.RankedFriendly, null, 0)]
    [InlineData(BattleMatchType.Friendly, 1, 0)]
    [InlineData(BattleMatchType.Friendly, 2, 0)]
    [InlineData(BattleMatchType.Friendly, null, 0)]
    public void Completed_result_has_correct_rating_change(
        BattleMatchType type, int? winner, int expected)
    {
        var session = CreateSession(
            type, BattleMatchStatus.Completed, winner);

        var result = factory.Create(
            session, session.PlayerA, session.PlayerB,
            1, 1, 1200, 1200);

        Assert.Equal(expected, result.RatingChange);
        Assert.Equal(1200, result.RatingBefore);
        Assert.Equal(1200 + expected, result.RatingAfter);

        var expectedOutcome = winner switch
        {
            1 => BattleOutcome.Win,
            2 => BattleOutcome.Loss,
            _ => BattleOutcome.Draw
        };

        Assert.Equal(expectedOutcome, result.Outcome);
    }

    [Theory]
    [InlineData(BattleMatchType.Ranked)]
    [InlineData(BattleMatchType.RankedFriendly)]
    [InlineData(BattleMatchType.Friendly)]
    public void Cancelled_match_never_changes_rating(
        BattleMatchType type)
    {
        var session = CreateSession(
            type, BattleMatchStatus.Cancelled, null);

        var result = factory.Create(
            session, session.PlayerA, session.PlayerB,
            1, 1, 1200, 1200);

        Assert.Equal(BattleOutcome.Cancelled, result.Outcome);
        Assert.Equal(0, result.RatingChange);
        Assert.Equal(1200, result.RatingAfter);
    }

    [Fact]
    public void Player_statistics_are_preserved()
    {
        var session = CreateSession(
            BattleMatchType.Ranked,
            BattleMatchStatus.Completed, 1);

        var result = factory.Create(
            session, session.PlayerA, session.PlayerB,
            1, 1, 1200, 1200);

        Assert.Equal(session.Id, result.MatchId);
        Assert.Equal(1, result.PlayerSlot);
        Assert.Equal(1, result.UserId);
        Assert.Equal(350.25m, result.Score);
        Assert.Equal(4, result.SolvedCount);
        Assert.Equal(2, result.SkippedCount);
        Assert.Equal(3, result.WrongMoves);
        Assert.Equal(8, result.CorrectMoves);
    }

    [Fact]
    public void Deleted_user_can_have_anonymous_result()
    {
        var session = CreateSession(
            BattleMatchType.Ranked,
            BattleMatchStatus.Cancelled, null);

        var result = factory.Create(
            session, session.PlayerA, session.PlayerB,
            1, null, 1200, 1200);

        Assert.Null(result.UserId);
        Assert.Equal(0, result.RatingChange);
    }

    [Fact]
    public void Forfeit_flag_is_preserved()
    {
        var session = CreateSession(
            BattleMatchType.Ranked,
            BattleMatchStatus.Completed, 2);

        session.PlayerA.IsForfeited = true;

        var result = factory.Create(
            session, session.PlayerA, session.PlayerB,
            1, 1, 1200, 1200);

        Assert.True(result.IsForfeit);
        Assert.Equal(BattleOutcome.Loss, result.Outcome);
    }

    [Fact]
    public void Rating_cannot_be_negative()
    {
        var session = CreateSession(
            BattleMatchType.Ranked,
            BattleMatchStatus.Completed, 2);

        var result = factory.Create(
            session, session.PlayerA, session.PlayerB,
            1, 1, 0, 0);

        Assert.Equal(0, result.RatingAfter);
        Assert.Equal(0, result.RatingChange);
    }

    [Fact]
    public void Rating_cannot_overflow()
    {
        var session = CreateSession(
            BattleMatchType.Ranked,
            BattleMatchStatus.Completed, 1);

        var result = factory.Create(
            session, session.PlayerA, session.PlayerB,
            1, 1, int.MaxValue, int.MaxValue);

        Assert.Equal(int.MaxValue, result.RatingAfter);
        Assert.Equal(0, result.RatingChange);
    }

    [Theory]
    [InlineData(BattleMatchStatus.Waiting)]
    [InlineData(BattleMatchStatus.Active)]
    public void Nonterminal_match_cannot_create_result(
        BattleMatchStatus status)
    {
        var session = CreateSession(
            BattleMatchType.Ranked, status, null);

        Assert.Throws<InvalidOperationException>(
            () => factory.Create(
                session, session.PlayerA, session.PlayerB,
                1, 1, 1200, 1200));
    }
}