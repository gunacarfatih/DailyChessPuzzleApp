using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Battle;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BattleInvitationRulesTests
{
    private static readonly DateTime Now =
        new(2026, 12, 14, 10, 0, 0, DateTimeKind.Utc);

    private static BattleInvitation Create()
    {
        return new BattleInvitation
        {
            Id = Guid.NewGuid(),
            SenderId = 1,
            RecipientId = 2,
            DurationSeconds = 180,
            MatchType = BattleMatchType.RankedFriendly,
            Status = BattleInvitationStatus.Pending,
            CreatedAtUtc = Now,
            ExpiresAtUtc = Now.AddSeconds(60)
        };
    }

    [Theory]
    [InlineData(0, true)]
    [InlineData(1, true)]
    [InlineData(30, true)]
    [InlineData(59, true)]
    [InlineData(60, false)]
    [InlineData(61, false)]
    [InlineData(120, false)]
    public void Invitation_has_sixty_second_validity(
        int seconds, bool expected)
    {
        Assert.Equal(expected,
            BattleInvitationRules.IsPending(
                Create(), Now.AddSeconds(seconds)));
    }

    [Theory]
    [InlineData(BattleInvitationStatus.Accepted)]
    [InlineData(BattleInvitationStatus.Rejected)]
    [InlineData(BattleInvitationStatus.Cancelled)]
    [InlineData(BattleInvitationStatus.Expired)]
    public void Terminal_invitation_is_not_pending(
        BattleInvitationStatus status)
    {
        var invitation = Create();
        invitation.Status = status;

        Assert.False(
            BattleInvitationRules.IsPending(invitation, Now));
    }

    [Theory]
    [InlineData(1, BattleInvitationStatus.Accepted, false)]
    [InlineData(2, BattleInvitationStatus.Accepted, true)]
    [InlineData(3, BattleInvitationStatus.Accepted, false)]
    [InlineData(1, BattleInvitationStatus.Rejected, false)]
    [InlineData(2, BattleInvitationStatus.Rejected, true)]
    [InlineData(3, BattleInvitationStatus.Rejected, false)]
    [InlineData(1, BattleInvitationStatus.Cancelled, true)]
    [InlineData(2, BattleInvitationStatus.Cancelled, false)]
    [InlineData(3, BattleInvitationStatus.Cancelled, false)]
    [InlineData(1, BattleInvitationStatus.Expired, false)]
    [InlineData(2, BattleInvitationStatus.Expired, false)]
    [InlineData(1, BattleInvitationStatus.Pending, false)]
    [InlineData(2, BattleInvitationStatus.Pending, false)]
    public void Only_authorized_player_can_respond(
        int userId,
        BattleInvitationStatus status,
        bool expected)
    {
        Assert.Equal(expected,
            BattleInvitationRules.CanRespond(
                Create(), userId, status));
    }

    [Theory]
    [InlineData(BattleInvitationStatus.Accepted)]
    [InlineData(BattleInvitationStatus.Rejected)]
    [InlineData(BattleInvitationStatus.Cancelled)]
    [InlineData(BattleInvitationStatus.Expired)]
    public void Valid_transition_updates_status_and_version(
        BattleInvitationStatus status)
    {
        var invitation = Create();

        if (status == BattleInvitationStatus.Accepted)
        {
            invitation.MatchId = Guid.NewGuid();
        }

        var responseTime = status == BattleInvitationStatus.Expired
            ? invitation.ExpiresAtUtc
            : Now.AddSeconds(10);

        BattleInvitationRules.Transition(
            invitation, status, responseTime);

        Assert.Equal(status, invitation.Status);
        Assert.Equal(responseTime, invitation.RespondedAtUtc);
        Assert.Equal(1L, invitation.Version);
    }

    [Fact]
    public void Acceptance_requires_match_id()
    {
        var invitation = Create();

        Assert.Throws<InvalidOperationException>(
            () => BattleInvitationRules.Transition(
                invitation,
                BattleInvitationStatus.Accepted,
                Now));

        Assert.Equal(
            BattleInvitationStatus.Pending,
            invitation.Status);

        Assert.Equal(0L, invitation.Version);
        Assert.Null(invitation.RespondedAtUtc);
    }

    [Theory]
    [InlineData(BattleInvitationStatus.Accepted)]
    [InlineData(BattleInvitationStatus.Rejected)]
    [InlineData(BattleInvitationStatus.Cancelled)]
    [InlineData(BattleInvitationStatus.Expired)]
    public void Terminal_invitation_cannot_transition_again(
        BattleInvitationStatus status)
    {
        var invitation = Create();
        invitation.Status = status;

        Assert.Throws<InvalidOperationException>(
            () => BattleInvitationRules.Transition(
                invitation,
                BattleInvitationStatus.Cancelled,
                Now));

        Assert.Equal(status, invitation.Status);
    }

    [Theory]
    [InlineData(BattleInvitationStatus.Pending)]
    [InlineData((BattleInvitationStatus)999)]
    public void Invalid_target_status_is_rejected(
        BattleInvitationStatus status)
    {
        Assert.Throws<ArgumentOutOfRangeException>(
            () => BattleInvitationRules.Transition(
                Create(), status, Now));
    }

    [Fact]
    public void Rematch_reference_survives_acceptance()
    {
        var invitation = Create();

        var previousMatch = Guid.NewGuid();
        var newMatch = Guid.NewGuid();

        invitation.RematchOfId = previousMatch;
        invitation.MatchId = newMatch;

        BattleInvitationRules.Transition(
            invitation,
            BattleInvitationStatus.Accepted,
            Now);

        Assert.Equal(previousMatch, invitation.RematchOfId);
        Assert.Equal(newMatch, invitation.MatchId);
        Assert.NotEqual(
            invitation.RematchOfId,
            invitation.MatchId);
    }

    [Theory]
    [InlineData(BattleMatchType.Ranked, false)]
    [InlineData(BattleMatchType.Friendly, true)]
    [InlineData(BattleMatchType.RankedFriendly, true)]
    [InlineData((BattleMatchType)999, false)]
    public void Only_friend_match_types_are_valid_invitations(
        BattleMatchType type, bool expected)
    {
        Assert.Equal(expected,
            BattleMatchTypeRules.IsValidInvitationType(type));
    }

    [Theory]
    [InlineData(BattleMatchType.Ranked, true)]
    [InlineData(BattleMatchType.RankedFriendly, true)]
    [InlineData(BattleMatchType.Friendly, false)]
    public void Only_rated_match_types_affect_elo(
        BattleMatchType type, bool expected)
    {
        Assert.Equal(expected,
            BattleMatchTypeRules.IsRated(type));
    }
}