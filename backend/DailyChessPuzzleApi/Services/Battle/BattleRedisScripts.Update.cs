namespace DailyChessPuzzleApi.Services.Battle;

internal static partial class BattleRedisScripts
{
    internal const string Update = """
        local raw = redis.call('GET', KEYS[1])

        if not raw then
            return {2, ''}
        end

        local current = cjson.decode(raw)
        local proposed = cjson.decode(ARGV[1])
        local expectedVersion = tonumber(ARGV[2])
        local operationId = ARGV[3]
        local fingerprint = ARGV[4]
        local operationJson = ARGV[5]
        local maxOperations = tonumber(ARGV[6])
        local maxResponseBytes = tonumber(ARGV[7])
        local finalizedTtl = tonumber(ARGV[8])
        local matchId = ARGV[9]

        if operationId ~= '' then
            local previous = redis.call(
                'HGET', KEYS[2], operationId)

            if previous then
                local record = cjson.decode(previous)

                if record.fingerprint ~= fingerprint
                    or record.userId ~= tonumber(ARGV[10]) then
                    return {6, ''}
                end

                return {5, previous}
            end
        end

        if current.version ~= expectedVersion then
            return {3, ''}
        end

        if proposed.version ~= expectedVersion + 1 then
            return {3, ''}
        end

        if current.id ~= proposed.id
            or current.type ~= proposed.type
            or current.ratingDay ~= proposed.ratingDay
            or current.durationSeconds ~= proposed.durationSeconds
            or current.playerA.userId ~= proposed.playerA.userId
            or current.playerB.userId ~= proposed.playerB.userId
            or current.playerA.ratingAtStart ~= proposed.playerA.ratingAtStart
            or current.playerB.ratingAtStart ~= proposed.playerB.ratingAtStart
            or current.createdAtUtc ~= proposed.createdAtUtc
            or current.invitationId ~= proposed.invitationId
            or current.rematchOfId ~= proposed.rematchOfId then
            return {4, ''}
        end

        if current.isFinalized then
            return {4, ''}
        end

        local terminal =
            current.status == 3 or current.status == 4

        if terminal then
            if not proposed.isFinalized
                or operationId ~= '' then
                return {4, ''}
            end

            if proposed.status ~= current.status then
                if current.status ~= 3
                    or proposed.status ~= 4
                    or proposed.winnerUserId ~= cjson.null
                    or proposed.completionReason ~= 5 then
                    return {4, ''}
                end
            else
                if proposed.winnerUserId ~= current.winnerUserId
                    or proposed.completionReason ~= current.completionReason
                    or proposed.completedAtUtc ~= current.completedAtUtc then
                    return {4, ''}
                end
            end

            if proposed.completedAtUtc == cjson.null
                or proposed.completionReason == cjson.null then
                return {4, ''}
            end

            local function deepEqual(a, b)
                if type(a) ~= type(b) then
                    return false
                end

                if type(a) ~= 'table' then
                    return a == b
                end

                for k, v in pairs(a) do
                    if not deepEqual(v, b[k]) then
                        return false
                    end
                end

                for k, v in pairs(b) do
                    if not deepEqual(v, a[k]) then
                        return false
                    end
                end

                return true
            end

            current.version = proposed.version
            current.isFinalized = true
            current.status = proposed.status
            current.winnerUserId = proposed.winnerUserId
            current.completionReason = proposed.completionReason
            current.completedAtUtc = proposed.completedAtUtc

            if not deepEqual(current, proposed) then
                return {4, ''}
            end

            redis.call(
                'SET', KEYS[1], ARGV[1],
                'EX', finalizedTtl)

            redis.call('EXPIRE', KEYS[2], finalizedTtl)
            redis.call('SREM', KEYS[5], matchId)

            if redis.call('GET', KEYS[3]) == matchId then
                redis.call('DEL', KEYS[3])
            end

            if redis.call('GET', KEYS[4]) == matchId then
                redis.call('DEL', KEYS[4])
            end

            return {1, ''}
        end

        if proposed.isFinalized then
            return {4, ''}
        end

        if proposed.status < current.status
            or proposed.status > 4 then
            return {4, ''}
        end

        if current.status == 2 then
            if current.startedAtUtc ~= proposed.startedAtUtc
                or current.deadlineUtc ~= proposed.deadlineUtc then
                return {4, ''}
            end
        end

        if #current.puzzles > #proposed.puzzles then
            return {4, ''}
        end

        for i = 1, #current.puzzles do
            local a = current.puzzles[i]
            local b = proposed.puzzles[i]

            if a.position ~= b.position
                or a.puzzleId ~= b.puzzleId
                or a.rating ~= b.rating then
                return {4, ''}
            end
        end

        local function validPlayer(old, new)
            return new.puzzlePosition >= old.puzzlePosition
                and new.solvedCount >= old.solvedCount
                and new.skippedCount >= old.skippedCount
                and new.wrongMoves >= old.wrongMoves
                and new.correctMoves >= old.correctMoves
                and (not old.isForfeited or new.isForfeited)
        end

        if not validPlayer(current.playerA, proposed.playerA)
            or not validPlayer(current.playerB, proposed.playerB) then
            return {4, ''}
        end

        local oldA = current.playerA.actionVersion or 0
        local oldB = current.playerB.actionVersion or 0
        local newA = proposed.playerA.actionVersion or 0
        local newB = proposed.playerB.actionVersion or 0

        if operationId == '' then
            if newA ~= oldA or newB ~= oldB then
                return {4, ''}
            end
        end

        if operationId ~= '' then
            local actor = tonumber(ARGV[10])

            if actor == current.playerA.userId then
                if newA ~= oldA + 1 or newB ~= oldB then
                    return {4, ''}
                end
            elseif actor == current.playerB.userId then
                if newB ~= oldB + 1 or newA ~= oldA then
                    return {4, ''}
                end
            end

            if actor ~= current.playerA.userId
                and actor ~= current.playerB.userId then
                return {10, ''}
            end

            if current.status ~= 2 then
                return {4, ''}
            end

            local time = redis.call('TIME')
            local nowMs =
                tonumber(time[1]) * 1000
                + math.floor(tonumber(time[2]) / 1000)

            local deadlineMs = tonumber(ARGV[11])

            if deadlineMs <= 0 or nowMs >= deadlineMs then
                return {9, ''}
            end

            if redis.call('HLEN', KEYS[2]) >= maxOperations then
                return {7, ''}
            end

            if string.len(operationJson) > maxResponseBytes then
                return {8, ''}
            end
        end

        redis.call('SET', KEYS[1], ARGV[1])

        if operationId ~= '' then
            redis.call(
                'HSET', KEYS[2],
                operationId, operationJson)
        end

        return {1, ''}
        """;
}