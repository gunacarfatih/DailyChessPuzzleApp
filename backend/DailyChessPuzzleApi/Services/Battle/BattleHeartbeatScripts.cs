namespace DailyChessPuzzleApi.Services.Battle;

internal static class BattleHeartbeatScripts
{
    public const string Touch = """
        local time = redis.call('TIME')
        local now = tonumber(time[1]) * 1000
            + math.floor(tonumber(time[2]) / 1000)

        local expires = now + tonumber(ARGV[2])

        redis.call(
            'ZREMRANGEBYSCORE',
            KEYS[1],
            '-inf',
            now)

        redis.call(
            'ZADD',
            KEYS[1],
            expires,
            ARGV[1])

        redis.call(
            'EXPIRE',
            KEYS[1],
            tonumber(ARGV[3]))

        return 1
        """;

    public const string IsConnected = """
        local time = redis.call('TIME')
        local now = tonumber(time[1]) * 1000
            + math.floor(tonumber(time[2]) / 1000)

        redis.call(
            'ZREMRANGEBYSCORE',
            KEYS[1],
            '-inf',
            now)

        return redis.call('ZCARD', KEYS[1])
        """;
}