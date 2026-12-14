namespace DailyChessPuzzleApi.Services.Battle;

internal static partial class BattleQueueScripts
{
    internal const string Match = """
        local firstRaw = redis.call('GET', KEYS[1])
        local secondRaw = redis.call('GET', KEYS[2])

        if not firstRaw or not secondRaw then
            return 7
        end

        local first = cjson.decode(firstRaw)
        local second = cjson.decode(secondRaw)

        if first.ticketId ~= ARGV[1]
            or second.ticketId ~= ARGV[2] then
            return 7
        end

        if first.userId == second.userId
            or first.durationSeconds ~= second.durationSeconds then
            return 7
        end

        if redis.call('EXISTS', KEYS[3]) == 1
            or redis.call('EXISTS', KEYS[4]) == 1 then
            return 3
        end

        if redis.call('EXISTS', KEYS[5]) == 1 then
            return 7
        end

        local session = cjson.decode(ARGV[3])

        if session.version ~= 0
            or session.isFinalized
            or session.type ~= 1
            or session.status ~= 1
            or session.playerA.userId ~= first.userId
            or session.playerB.userId ~= second.userId
            or session.playerA.ratingAtStart ~= first.rating
            or session.playerB.ratingAtStart ~= second.rating
            or session.durationSeconds ~= first.durationSeconds then
            return 7
        end

        local firstScore = redis.call(
            'ZSCORE', KEYS[6], ARGV[5])

        local secondScore = redis.call(
            'ZSCORE', KEYS[6], ARGV[6])

        if not firstScore or not secondScore then
            return 7
        end

        local time = redis.call('TIME')
        local nowMs = tonumber(time[1]) * 1000
            + math.floor(tonumber(time[2]) / 1000)

        local initialRange = tonumber(ARGV[7])
        local maximumRange = tonumber(ARGV[8])
        local rangeStep = tonumber(ARGV[9])
        local expansionMs = tonumber(ARGV[10])

        local function allowedRange(enqueuedMs)
            local waited = math.max(
                0, nowMs - tonumber(enqueuedMs))

            return math.min(
                maximumRange,
                initialRange +
                math.floor(waited / expansionMs) * rangeStep)
        end

        local range = math.min(
            allowedRange(firstScore),
            allowedRange(secondScore))

        if math.abs(first.rating - second.rating) > range then
            return 7
        end

        redis.call('SET', KEYS[5], ARGV[3])
        redis.call('SET', KEYS[3], ARGV[4])
        redis.call('SET', KEYS[4], ARGV[4])
        redis.call('SADD', KEYS[7], ARGV[4])

        redis.call('DEL', KEYS[1], KEYS[2])

        redis.call(
            'ZREM', KEYS[6],
            ARGV[5], ARGV[6])

        return 6
        """;
}