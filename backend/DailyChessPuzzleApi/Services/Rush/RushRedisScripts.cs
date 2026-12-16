namespace DailyChessPuzzleApi.Services.Rush;

internal static class RushRedisScripts
{
    internal const string Create = """
        if redis.call('EXISTS', KEYS[1]) == 1
            or redis.call('EXISTS', KEYS[2]) == 1 then
            return 0
        end

        local session = cjson.decode(ARGV[1])
        local time = redis.call('TIME')
        local now = tonumber(time[1]) * 1000
            + math.floor(tonumber(time[2]) / 1000)

        local remaining =
            session.deadlineUnixMilliseconds - now

        if remaining <= 0 then
            return 0
        end

        redis.call('SET', KEYS[1], ARGV[1])
        redis.call(
            'SET', KEYS[2], ARGV[2],
            'PX', remaining)

        return 1
        """;

    internal const string Update = """
        local raw = redis.call('GET', KEYS[1])

        if not raw then
            return {2, ''}
        end

        local current = cjson.decode(raw)
        local updated = cjson.decode(ARGV[2])
        local hasOperation = ARGV[3] ~= ''

        if updated.id ~= current.id
            or updated.userId ~= current.userId
            or updated.clientId ~= current.clientId
            or updated.countryCode ~= current.countryCode
            or updated.durationSeconds ~= current.durationSeconds
            or updated.startedAtUtc ~= current.startedAtUtc
            or updated.deadlineUtc ~= current.deadlineUtc
            or updated.deadlineUnixMilliseconds
                ~= current.deadlineUnixMilliseconds then
            return {4, ''}
        end

        local operationType = redis.call('TYPE', KEYS[2]).ok

        if operationType ~= 'none' and operationType ~= 'hash' then
            return redis.error_reply('Invalid Rush operations key')
        end

        if hasOperation then
            local previous = redis.call('HGET', KEYS[2], ARGV[3])

            if previous then
                local record = cjson.decode(previous)

                if record.fingerprint ~= ARGV[4] then
                    return {6, ''}
                end

                return {5, previous}
            end
        end

        if hasOperation and current.status == 1 then
            local time = redis.call('TIME')
            local now = tonumber(time[1]) * 1000
                + math.floor(tonumber(time[2]) / 1000)

            if now >= current.deadlineUnixMilliseconds then
                return {9, ''}
            end

            if redis.call('GET', KEYS[3]) ~= ARGV[9] then
                return {4, ''}
            end
        end

        if current.version ~= tonumber(ARGV[1]) then
            return {3, ''}
        end

        if updated.version ~= current.version + 1 then
            return {3, ''}
        end

        if current.isFinalized == true then
            return {4, ''}
        end

        if current.status == 1 then
            if updated.isFinalized == true
                or (hasOperation and updated.status == 5)
                or updated.status < 1
                or updated.status > 5 then
                return {4, ''}
            end

            if updated.score < current.score
                or updated.score > current.score + 1
                or updated.wrongMoves < current.wrongMoves
                or updated.wrongMoves > current.wrongMoves + 1 then
                return {4, ''}
            end

            if updated.score > current.score
                and updated.wrongMoves > current.wrongMoves then
                return {4, ''}
            end

            if not hasOperation then
                if (updated.status ~= 2 and updated.status ~= 5)
                    or updated.score ~= current.score
                    or updated.wrongMoves ~= current.wrongMoves
                    or updated.currentPuzzleId ~= current.currentPuzzleId
                    or updated.currentMoveIndex ~= current.currentMoveIndex then
                    return {4, ''}
                end

                local time = redis.call('TIME')
                local now = tonumber(time[1]) * 1000
                    + math.floor(tonumber(time[2]) / 1000)

                if updated.status == 2
                    and now < current.deadlineUnixMilliseconds then
                    return {4, ''}
                end

                if updated.status == 5 then
                    if now >= current.deadlineUnixMilliseconds then
                        return {9, ''}
                    end

                    if redis.call('GET', KEYS[3]) ~= ARGV[9] then
                        return {4, ''}
                    end
                end
            end

            if updated.status == 1
                and updated.completedAtUtc ~= cjson.null then
                return {4, ''}
            end

            if updated.status ~= 1
                and updated.completedAtUtc == cjson.null then
                return {4, ''}
            end
        else
            if hasOperation
                or updated.status ~= current.status
                or updated.isFinalized ~= true
                or updated.score ~= current.score
                or updated.wrongMoves ~= current.wrongMoves
                or updated.completedAtUtc ~= current.completedAtUtc then
                return {4, ''}
            end
        end

        if hasOperation then
            if redis.call('HLEN', KEYS[2]) >= tonumber(ARGV[6]) then
                return {7, ''}
            end

            local record = cjson.decode(ARGV[5])

            if record.appliedVersion ~= updated.version
                or record.fingerprint ~= ARGV[4] then
                return {4, ''}
            end

            if string.len(record.responseJson) > tonumber(ARGV[7]) then
                return {8, ''}
            end
        end

        redis.call('SET', KEYS[1], ARGV[2])

        if hasOperation then
            redis.call('HSET', KEYS[2], ARGV[3], ARGV[5])
        end

        if updated.status ~= 1 then
            if redis.call('GET', KEYS[3]) == ARGV[9] then
                redis.call('DEL', KEYS[3])
            end
        end

        if updated.isFinalized == true then
            redis.call('PEXPIRE', KEYS[1], ARGV[8])
            redis.call('PEXPIRE', KEYS[2], ARGV[8])
        end

        return {1, ARGV[5]}
        """;
}
