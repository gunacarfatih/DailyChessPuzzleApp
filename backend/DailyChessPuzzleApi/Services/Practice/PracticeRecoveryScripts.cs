namespace DailyChessPuzzleApi.Services.Practice;

internal static class PracticeRecoveryScripts
{
    internal const string Acknowledge = """
        local raw = redis.call('GET', KEYS[1])

        if not raw then
            return 0
        end

        local session = cjson.decode(raw)
        local ids = cjson.decode(ARGV[1])
        local acknowledged = {}

        for _, id in ipairs(ids) do
            acknowledged[id] = true
        end

        local pending = {}

        for _, attempt in ipairs(session.pendingAttempts or {}) do
            if not acknowledged[attempt.id] then
                table.insert(pending, attempt)
            end
        end

        local removed = #(session.pendingAttempts or {}) - #pending

        if removed == 0 then
            return 0
        end

        -- Preserve JSON array representation by replacing
        -- only the pendingAttempts property in the raw JSON.
        local encoded = '[]'

        if #pending > 0 then
            encoded = cjson.encode(pending)
        end

        -- Decode and encode the full document, repairing
        -- empty arrays produced by Redis Lua cjson.
        session.pendingAttempts = pending

        local result = cjson.encode(session)

        local arrays = {
            'pendingAttempts',
            'themes',
            'usedPuzzleIds',
            'hintedMoveIndices'
        }

        for _, name in ipairs(arrays) do
            result = string.gsub(
                result,
                '"' .. name .. '":{}',
                '"' .. name .. '":[]')
        end

        if #pending > 0 then
            redis.call('SET', KEYS[1], result)
        else
            local ttl = tonumber(ARGV[2])

            if session.status ~= 1 then
                ttl = tonumber(ARGV[3])
            end

            redis.call('SET', KEYS[1], result, 'PX', ttl)
        end

        return removed
        """;
}