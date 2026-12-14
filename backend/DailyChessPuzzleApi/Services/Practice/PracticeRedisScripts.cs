namespace DailyChessPuzzleApi.Services.Practice;

internal static class PracticeRedisScripts
{
    internal const string Create = """
        if redis.call('EXISTS', KEYS[1]) == 1
            or redis.call('EXISTS', KEYS[2]) == 1 then
            return 0
        end

        redis.call(
            'SET', KEYS[1], ARGV[1], 'PX', ARGV[3])

        redis.call(
            'SET', KEYS[2], ARGV[2], 'PX', ARGV[3])

        return 1
        """;

    internal const string Update = """
        local raw = redis.call('GET', KEYS[1])

        if not raw then
            return {2, ''}
        end

        local current = cjson.decode(raw)
        local updated = cjson.decode(ARGV[2])
        local operation = cjson.decode(ARGV[3])

        if updated.id ~= current.id
            or updated.userId ~= current.userId
            or updated.clientId ~= current.clientId
            or updated.startedAtUtc ~= current.startedAtUtc
            or updated.difficulty ~= current.difficulty then
            return {4, ''}
        end

        local previous = redis.call('GET', KEYS[2])

        if previous then
            local record = cjson.decode(previous)

            if record.fingerprint ~= operation.fingerprint then
                return {6, ''}
            end

            return {5, previous}
        end

        if current.version ~= tonumber(ARGV[1])
            or updated.version ~= current.version + 1
            or operation.appliedVersion ~= updated.version then
            return {3, ''}
        end

        if current.status ~= 1
            or updated.status < 1
            or updated.status > 4 then
            return {4, ''}
        end

        if redis.call('GET', KEYS[3]) ~= ARGV[4] then
            return {4, ''}
        end

        if updated.solvedCount < current.solvedCount
            or updated.perfectCount < current.perfectCount
            or updated.skippedCount < current.skippedCount
            or updated.revealedCount < current.revealedCount
            or updated.totalWrongMoves < current.totalWrongMoves
            or updated.totalCorrectMoves < current.totalCorrectMoves
            or updated.totalHints < current.totalHints then
            return {4, ''}
        end

        if updated.perfectCount > updated.solvedCount then
            return {4, ''}
        end

        if updated.status == 1
            and updated.completedAtUtc ~= cjson.null then
            return {4, ''}
        end

        if updated.status ~= 1
            and updated.completedAtUtc == cjson.null then
            return {4, ''}
        end

        if string.len(operation.responseJson)
            > tonumber(ARGV[7]) then
            return {7, ''}
        end

        local currentPending = {}

        for _, attempt in ipairs(current.pendingAttempts or {}) do
            currentPending[attempt.id] = true
        end

        local merged = {}

        for _, attempt in ipairs(updated.pendingAttempts or {}) do
            if currentPending[attempt.id]
                or attempt.puzzleId == current.currentPuzzleId
                    and current.currentOutcome == cjson.null
                    and updated.currentOutcome ~= cjson.null then
                table.insert(merged, attempt)
            end
        end

        updated.pendingAttempts = merged

        local updatedJson = cjson.encode(updated)

        local arrays = {
            'pendingAttempts',
            'themes',
            'usedPuzzleIds',
            'hintedMoveIndices'
        }

        for _, name in ipairs(arrays) do
            updatedJson = string.gsub(
                updatedJson,
                '"' .. name .. '":{}',
                '"' .. name .. '":[]')
        end

        local ttl = ARGV[5]

        if updated.status ~= 1 then
            ttl = ARGV[6]
        end

        if updated.pendingAttempts
            and #updated.pendingAttempts > 0 then
            redis.call('SET', KEYS[1], updatedJson)
        else
            redis.call(
                'SET', KEYS[1], updatedJson, 'PX', ttl)
        end

        redis.call(
            'SET', KEYS[2], ARGV[3], 'PX', ARGV[5])

        if updated.status == 1 then
            redis.call('PEXPIRE', KEYS[3], ARGV[5])
        else
            redis.call('DEL', KEYS[3])
        end

        return {1, ARGV[3]}
        """;
}