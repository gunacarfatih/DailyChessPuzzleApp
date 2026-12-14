namespace DailyChessPuzzleApi.Services.Social;

internal static class SocialPresenceRedisScripts
{
    internal const string Heartbeat = """
        local time = redis.call('TIME')
        local now = tonumber(time[1]) * 1000
            + math.floor(tonumber(time[2]) / 1000)

        local ttl = tonumber(ARGV[2])
        local expires = now + ttl

        redis.call('ZREMRANGEBYSCORE',
            KEYS[1], '-inf', now)

        redis.call('ZREMRANGEBYSCORE',
            KEYS[2], '-inf', now)

        redis.call('ZADD',
            KEYS[1], expires, ARGV[1])

        if redis.call('ZSCORE', KEYS[2], ARGV[1]) then
            redis.call('ZADD',
                KEYS[2], expires, ARGV[1])
        end

        redis.call('PEXPIRE', KEYS[1], ttl * 2)
        redis.call('PEXPIRE', KEYS[2], ttl * 2)

        redis.call('SET', KEYS[3],
            tostring(now), 'PX', ARGV[3])

        return 1
        """;

    internal const string Disconnect = """
        local time = redis.call('TIME')
        local now = tonumber(time[1]) * 1000
            + math.floor(tonumber(time[2]) / 1000)

        local removed = redis.call(
            'ZREM', KEYS[1], ARGV[1])

        redis.call('ZREM', KEYS[2], ARGV[1])

        redis.call('ZREMRANGEBYSCORE',
            KEYS[1], '-inf', now)

        redis.call('ZREMRANGEBYSCORE',
            KEYS[2], '-inf', now)

        if removed == 1 then
            redis.call('SET', KEYS[3],
                tostring(now), 'PX', ARGV[2])
        end

        return redis.call('ZCARD', KEYS[1])
        """;

    internal const string SetInGame = """
        local time = redis.call('TIME')
        local now = tonumber(time[1]) * 1000
            + math.floor(tonumber(time[2]) / 1000)

        redis.call('ZREMRANGEBYSCORE',
            KEYS[1], '-inf', now)

        redis.call('ZREMRANGEBYSCORE',
            KEYS[2], '-inf', now)

        local expires = redis.call(
            'ZSCORE', KEYS[1], ARGV[1])

        if not expires then
            return 0
        end

        if ARGV[2] == '1' then
            redis.call('ZADD',
                KEYS[2], expires, ARGV[1])

            redis.call('PEXPIRE',
                KEYS[2], tonumber(ARGV[3]) * 2)
        else
            redis.call('ZREM', KEYS[2], ARGV[1])
        end

        return 1
        """;

    internal const string Get = """
        local time = redis.call('TIME')
        local now = tonumber(time[1]) * 1000
            + math.floor(tonumber(time[2]) / 1000)

        redis.call('ZREMRANGEBYSCORE',
            KEYS[1], '-inf', now)

        redis.call('ZREMRANGEBYSCORE',
            KEYS[2], '-inf', now)

        local status = 0

        if redis.call('ZCARD', KEYS[1]) > 0 then
            status = 1

            if redis.call('ZCARD', KEYS[2]) > 0 then
                status = 2
            end
        end

        local lastSeen = redis.call('GET', KEYS[3])

        return {status, lastSeen or ''}
        """;
}