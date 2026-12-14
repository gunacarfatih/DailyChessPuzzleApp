using DailyChessPuzzleApi.Models.Social;
using DailyChessPuzzleApi.Services.Social;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class SocialRulesTests
{
    [Theory]
    [InlineData(1, 2, 1, 2)]
    [InlineData(2, 1, 1, 2)]
    [InlineData(100, 50, 50, 100)]
    [InlineData(50, 100, 50, 100)]
    [InlineData(1, int.MaxValue, 1, int.MaxValue)]
    public void NormalizePair_returns_ordered_users(
        int first,
        int second,
        int expectedA,
        int expectedB)
    {
        var result = SocialRules.NormalizePair(
            first, second);

        Assert.Equal(expectedA, result.UserAId);
        Assert.Equal(expectedB, result.UserBId);
    }

    [Theory]
    [InlineData(1, 1)]
    [InlineData(0, 1)]
    [InlineData(1, 0)]
    [InlineData(-1, 1)]
    [InlineData(1, -1)]
    [InlineData(0, 0)]
    public void NormalizePair_rejects_invalid_users(
        int first,
        int second)
    {
        Assert.Throws<ArgumentException>(
            () => SocialRules.NormalizePair(
                first, second));
    }

    [Theory]
    [InlineData(SocialAudience.Everyone, false, false, true)]
    [InlineData(SocialAudience.Everyone, true, false, true)]
    [InlineData(SocialAudience.Everyone, false, true, false)]
    [InlineData(SocialAudience.Everyone, true, true, false)]
    [InlineData(SocialAudience.FriendsOnly, false, false, false)]
    [InlineData(SocialAudience.FriendsOnly, true, false, true)]
    [InlineData(SocialAudience.FriendsOnly, false, true, false)]
    [InlineData(SocialAudience.FriendsOnly, true, true, false)]
    [InlineData(SocialAudience.Nobody, false, false, false)]
    [InlineData(SocialAudience.Nobody, true, false, false)]
    [InlineData(SocialAudience.Nobody, false, true, false)]
    [InlineData(SocialAudience.Nobody, true, true, false)]
    public void Audience_rules_enforce_privacy(
        SocialAudience audience,
        bool areFriends,
        bool blocked,
        bool expected)
    {
        Assert.Equal(
            expected,
            SocialRules.IsAudienceAllowed(
                audience,
                areFriends,
                blocked));
    }

    [Theory]
    [InlineData(SocialAudience.FriendsOnly, true, false, true)]
    [InlineData(SocialAudience.FriendsOnly, false, false, false)]
    [InlineData(SocialAudience.FriendsOnly, true, true, false)]
    [InlineData(SocialAudience.Nobody, true, false, false)]
    [InlineData(SocialAudience.Nobody, false, false, false)]
    [InlineData(SocialAudience.Everyone, false, false, false)]
    public void Battle_invites_require_friendship(
        SocialAudience audience,
        bool areFriends,
        bool blocked,
        bool expected)
    {
        Assert.Equal(
            expected,
            SocialRules.CanSendBattleInvite(
                audience,
                areFriends,
                blocked));
    }

    [Theory]
    [InlineData(FriendRequestStatus.Pending, 1, true)]
    [InlineData(FriendRequestStatus.Pending, 0, false)]
    [InlineData(FriendRequestStatus.Pending, -1, false)]
    [InlineData(FriendRequestStatus.Accepted, 1, false)]
    [InlineData(FriendRequestStatus.Rejected, 1, false)]
    [InlineData(FriendRequestStatus.Cancelled, 1, false)]
    [InlineData(FriendRequestStatus.Expired, 1, false)]
    public void Pending_requests_respect_expiration(
        FriendRequestStatus status,
        int remainingSeconds,
        bool expected)
    {
        var now = new DateTime(
            2026, 12, 14, 12, 0, 0,
            DateTimeKind.Utc);

        var request = new FriendRequest
        {
            Status = status,
            CreatedAtUtc = now.AddDays(-1),
            ExpiresAtUtc = now.AddSeconds(
                remainingSeconds)
        };

        Assert.Equal(
            expected,
            SocialRules.IsPending(request, now));
    }

    [Fact]
    public void Default_privacy_settings_are_valid()
    {
        var settings = new SocialPrivacySettings();

        Assert.True(
            SocialRules.IsValidPrivacy(settings));
    }

    [Fact]
    public void Default_messages_allow_non_friends()
    {
        var settings = new SocialPrivacySettings();

        Assert.Equal(
            SocialAudience.Everyone,
            settings.Messages);

        Assert.True(
            SocialRules.IsAudienceAllowed(
                settings.Messages,
                false,
                false));
    }

    [Fact]
    public void Friend_requests_cannot_use_friends_only()
    {
        var settings = new SocialPrivacySettings
        {
            FriendRequests = SocialAudience.FriendsOnly
        };

        Assert.False(
            SocialRules.IsValidPrivacy(settings));
    }

    [Fact]
    public void Battle_invites_cannot_use_everyone()
    {
        var settings = new SocialPrivacySettings
        {
            BattleInvites = SocialAudience.Everyone
        };

        Assert.False(
            SocialRules.IsValidPrivacy(settings));
    }

    [Fact]
    public void Unknown_message_audience_is_invalid()
    {
        var settings = new SocialPrivacySettings
        {
            Messages = (SocialAudience)999
        };

        Assert.False(
            SocialRules.IsValidPrivacy(settings));
    }

    [Theory]
    [InlineData(6, false)]
    [InlineData(7, true)]
    [InlineData(8, true)]
    [InlineData(30, true)]
    public void Rejected_request_cooldown_is_enforced(
        int elapsedDays,
        bool expected)
    {
        var now = new DateTime(
            2026, 12, 14, 12, 0, 0,
            DateTimeKind.Utc);

        var request = new FriendRequest
        {
            Status = FriendRequestStatus.Rejected,
            RespondedAtUtc = now.AddDays(-elapsedDays)
        };

        Assert.Equal(
            expected,
            SocialRules.CanRetryRejectedRequest(
                request, now, 7));
    }
}