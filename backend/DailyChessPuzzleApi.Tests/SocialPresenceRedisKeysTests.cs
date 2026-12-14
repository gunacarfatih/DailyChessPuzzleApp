using DailyChessPuzzleApi.Services.Social;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class SocialPresenceRedisKeysTests
{
    [Fact]
    public void Connections_key_has_expected_namespace()
    {
        Assert.Equal(
            "checkrix:social:{presence:42}:connections",
            SocialPresenceRedisKeys.Connections(
                "checkrix", 42));
    }

    [Fact]
    public void Game_connections_key_has_expected_namespace()
    {
        Assert.Equal(
            "checkrix:social:{presence:42}:games",
            SocialPresenceRedisKeys.GameConnections(
                "checkrix", 42));
    }

    [Fact]
    public void Last_seen_key_has_expected_namespace()
    {
        Assert.Equal(
            "checkrix:social:{presence:42}:last-seen",
            SocialPresenceRedisKeys.LastSeen(
                "checkrix", 42));
    }

    [Fact]
    public void Different_users_have_different_keys()
    {
        Assert.NotEqual(
            SocialPresenceRedisKeys.Connections(
                "checkrix", 1),
            SocialPresenceRedisKeys.Connections(
                "checkrix", 2));
    }

    [Fact]
    public void Different_prefixes_are_isolated()
    {
        Assert.NotEqual(
            SocialPresenceRedisKeys.Connections(
                "production", 1),
            SocialPresenceRedisKeys.Connections(
                "test", 1));
    }

    [Fact]
    public void User_keys_share_the_same_cluster_hash_tag()
    {
        Assert.Contains(
            "{presence:42}",
            SocialPresenceRedisKeys.Connections(
                "checkrix", 42));

        Assert.Contains(
            "{presence:42}",
            SocialPresenceRedisKeys.GameConnections(
                "checkrix", 42));

        Assert.Contains(
            "{presence:42}",
            SocialPresenceRedisKeys.LastSeen(
                "checkrix", 42));
    }
}