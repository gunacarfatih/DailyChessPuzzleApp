using DailyChessPuzzleApi.Services.Rush;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class RushRedisKeysTests
{
    [Fact]
    public void Session_and_operations_have_distinct_keys()
    {
        var id = Guid.NewGuid();

        Assert.NotEqual(
            RushRedisKeys.Session("test", id).ToString(),
            RushRedisKeys.Operations("test", id).ToString());
    }

    [Fact]
    public void Session_keys_are_isolated_by_id()
    {
        Assert.NotEqual(
            RushRedisKeys.Session("test", Guid.NewGuid()).ToString(),
            RushRedisKeys.Session("test", Guid.NewGuid()).ToString());
    }

    [Fact]
    public void Session_keys_are_isolated_by_prefix()
    {
        var id = Guid.NewGuid();

        Assert.NotEqual(
            RushRedisKeys.Session("test-a", id).ToString(),
            RushRedisKeys.Session("test-b", id).ToString());
    }

    [Fact]
    public void Owner_key_is_stable_for_registered_user()
    {
        Assert.Equal(
            RushRedisKeys.Owner("test", 42, null).ToString(),
            RushRedisKeys.Owner("test", 42, "client-a").ToString());
    }

    [Fact]
    public void Different_users_have_different_owner_keys()
    {
        Assert.NotEqual(
            RushRedisKeys.Owner("test", 1, null).ToString(),
            RushRedisKeys.Owner("test", 2, null).ToString());
    }

    [Fact]
    public void Different_guests_have_different_owner_keys()
    {
        Assert.NotEqual(
            RushRedisKeys.Owner("test", null, "guest-a").ToString(),
            RushRedisKeys.Owner("test", null, "guest-b").ToString());
    }

    [Fact]
    public void Guest_and_user_keys_are_isolated()
    {
        Assert.NotEqual(
            RushRedisKeys.Owner("test", 42, null).ToString(),
            RushRedisKeys.Owner("test", null, "42").ToString());
    }

    [Fact]
    public void Redis_session_keys_share_cluster_hash_tag()
    {
        var id = Guid.NewGuid();

        Assert.Contains(
            "{rush}",
            RushRedisKeys.Session("test", id).ToString());

        Assert.Contains(
            "{rush}",
            RushRedisKeys.Operations("test", id).ToString());

        Assert.Contains(
            "{rush}",
            RushRedisKeys.Owner("test", 1, null).ToString());
    }

    [Fact]
    public void Empty_session_id_is_rejected()
    {
        Assert.Throws<ArgumentException>(() =>
            RushRedisKeys.Session("test", Guid.Empty));
    }

    [Fact]
    public void Cache_generations_are_isolated_by_duration()
    {
        Assert.NotEqual(
            RushLeaderboardCacheKeys.Generation(180),
            RushLeaderboardCacheKeys.Generation(300));
    }

    [Fact]
    public void Cache_snapshots_are_isolated_by_all_dimensions()
    {
        var date = new DateOnly(2026, 12, 14);

        var original = RushLeaderboardCacheKeys.Snapshot(
            180, "daily", null, date, "gen1", 50);

        var alternatives = new[]
        {
            RushLeaderboardCacheKeys.Snapshot(
                300, "daily", null, date, "gen1", 50),

            RushLeaderboardCacheKeys.Snapshot(
                180, "weekly", null, date, "gen1", 50),

            RushLeaderboardCacheKeys.Snapshot(
                180, "daily", "TR", date, "gen1", 50),

            RushLeaderboardCacheKeys.Snapshot(
                180, "daily", null, date.AddDays(1), "gen1", 50),

            RushLeaderboardCacheKeys.Snapshot(
                180, "daily", null, date, "gen2", 50),

            RushLeaderboardCacheKeys.Snapshot(
                180, "daily", null, date, "gen1", 100)
        };

        Assert.All(
            alternatives,
            key => Assert.NotEqual(original, key));

        Assert.Equal(
            alternatives.Length,
            alternatives.Distinct().Count());
    }
}