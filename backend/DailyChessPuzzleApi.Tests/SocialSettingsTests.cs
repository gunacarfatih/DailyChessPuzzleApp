using DailyChessPuzzleApi.Settings;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class SocialSettingsTests
{
    [Fact]
    public void Social_feature_is_disabled_by_default()
    {
        Assert.False(new SocialSettings().Enabled);
    }

    [Fact]
    public void Default_friend_limit_is_500()
    {
        Assert.Equal(
            500,
            new SocialSettings().MaximumFriends);
    }

    [Fact]
    public void Default_pending_request_limit_is_50()
    {
        Assert.Equal(
            50,
            new SocialSettings()
                .MaximumOutgoingPendingRequests);
    }

    [Fact]
    public void Requests_expire_after_30_days()
    {
        Assert.Equal(
            30,
            new SocialSettings()
                .FriendRequestExpirationDays);
    }

    [Fact]
    public void Rejection_cooldown_is_7_days()
    {
        Assert.Equal(
            7,
            new SocialSettings()
                .RejectedRequestCooldownDays);
    }

    [Fact]
    public void Report_cooldown_is_24_hours()
    {
        Assert.Equal(
            24,
            new SocialSettings().ReportCooldownHours);
    }

    [Fact]
    public void Presence_ttl_is_90_seconds()
    {
        Assert.Equal(
            90,
            new SocialSettings().PresenceTtlSeconds);
    }

    [Fact]
    public void Presence_heartbeat_is_30_seconds()
    {
        Assert.Equal(
            30,
            new SocialSettings()
                .PresenceHeartbeatSeconds);
    }
}