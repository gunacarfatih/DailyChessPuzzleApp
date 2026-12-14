using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Social;

public static class SocialPresenceRedisKeys
{
    private static string Root(string prefix, int userId)
    {
        if (userId <= 0)
            throw new ArgumentOutOfRangeException(
                nameof(userId));

        return $"{prefix}:social:{{presence:{userId}}}";
    }

    public static RedisKey Connections(
        string prefix, int userId)
        => $"{Root(prefix, userId)}:connections";

    public static RedisKey GameConnections(
        string prefix, int userId)
        => $"{Root(prefix, userId)}:games";

    public static RedisKey LastSeen(
        string prefix, int userId)
        => $"{Root(prefix, userId)}:last-seen";
}