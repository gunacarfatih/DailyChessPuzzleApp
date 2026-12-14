using DailyChessPuzzleApi.Services.Practice;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class PracticeRedisKeysTests
{
    [Fact]
    public void Session_keys_are_deterministic()
    {
        var id = Guid.NewGuid();

        Assert.Equal(
            PracticeRedisKeys.Session("test", id),
            PracticeRedisKeys.Session("test", id));
    }

    [Fact]
    public void Different_sessions_have_different_keys()
    {
        Assert.NotEqual(
            PracticeRedisKeys.Session("test", Guid.NewGuid()),
            PracticeRedisKeys.Session("test", Guid.NewGuid()));
    }

    [Fact]
    public void Different_operations_have_different_keys()
    {
        var session = Guid.NewGuid();

        Assert.NotEqual(
            PracticeRedisKeys.Operation(
                "test", session, Guid.NewGuid()),
            PracticeRedisKeys.Operation(
                "test", session, Guid.NewGuid()));
    }

    [Fact]
    public void Different_users_have_different_owner_keys()
    {
        Assert.NotEqual(
            PracticeRedisKeys.Owner("test", 1, null),
            PracticeRedisKeys.Owner("test", 2, null));
    }

    [Fact]
    public void Different_guests_have_different_owner_keys()
    {
        Assert.NotEqual(
            PracticeRedisKeys.Owner("test", null, "guest-a"),
            PracticeRedisKeys.Owner("test", null, "guest-b"));
    }

    [Fact]
    public void Guest_and_user_keys_are_isolated()
    {
        Assert.NotEqual(
            PracticeRedisKeys.Owner("test", 1, null),
            PracticeRedisKeys.Owner("test", null, "1"));
    }

    [Fact]
    public void Guest_identifier_is_not_exposed()
    {
        var key = PracticeRedisKeys.Owner(
            "test", null, "private-client-identifier");

        Assert.DoesNotContain(
            "private-client-identifier", key);
    }

    [Fact]
    public void Keys_share_cluster_hash_tag()
    {
        var id = Guid.NewGuid();

        Assert.Contains(
            "{practice}",
            PracticeRedisKeys.Session("test", id));

        Assert.Contains(
            "{practice}",
            PracticeRedisKeys.Operation(
                "test", id, Guid.NewGuid()));

        Assert.Contains(
            "{practice}",
            PracticeRedisKeys.Owner("test", 1, null));
    }

    [Fact]
    public void Different_prefixes_are_isolated()
    {
        var id = Guid.NewGuid();

        Assert.NotEqual(
            PracticeRedisKeys.Session("first", id),
            PracticeRedisKeys.Session("second", id));
    }
}