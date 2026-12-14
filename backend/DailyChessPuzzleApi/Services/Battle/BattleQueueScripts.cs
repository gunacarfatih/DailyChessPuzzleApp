namespace DailyChessPuzzleApi.Services.Battle;

internal static partial class BattleQueueScripts
{
    internal const string Enqueue = """
        if redis.call('EXISTS', KEYS[1]) == 1 then
            return {3, ''}
        end

        local existing = redis.call('GET', KEYS[2])

        if existing then
            return {2, existing}
        end

        local time = redis.call('TIME')
        local nowMs = tonumber(time[1]) * 1000
            + math.floor(tonumber(time[2]) / 1000)

        redis.call('SET', KEYS[2], ARGV[1], 'EX', 120)
        redis.call('ZADD', KEYS[3], nowMs, ARGV[2])

        return {1, ARGV[1]}
        """;

    internal const string Cancel = """
        local raw = redis.call('GET', KEYS[1])

        if not raw then
            return 5
        end

        local ticket = cjson.decode(raw)

        if ticket.ticketId ~= ARGV[1] then
            return 7
        end

        redis.call('DEL', KEYS[1])
        redis.call('ZREM', KEYS[2], ARGV[2])

        return 4
        """;

    internal const string Cleanup = """
        local raw = redis.call('GET', KEYS[1])

        if not raw then
            redis.call('ZREM', KEYS[2], ARGV[1])
            return 1
        end

        local ticket = cjson.decode(raw)

        if ticket.durationSeconds ~= tonumber(ARGV[2]) then
            redis.call('ZREM', KEYS[2], ARGV[1])
            return 1
        end

        return 0
        """;
}