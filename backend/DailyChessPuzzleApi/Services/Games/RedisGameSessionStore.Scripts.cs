
using System.Runtime.CompilerServices;
using System.Text.Json;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Games;

public sealed partial class RedisGameSessionStore
{
    private const string ReadOperationScript = """
        local current = redis.call('GET', KEYS[1]) or redis.call('GET', KEYS[3])

        if not current then
            return nil
        end

        local session = cjson.decode(current)
        local userId = tonumber(ARGV[2])

        if userId then
            if session.userId ~= userId then
                return nil
            end
        elseif session.userId ~= cjson.null or session.clientId ~= ARGV[3] then
            return nil
        end

        return redis.call('HGET', KEYS[2], ARGV[1])
        """;

    private const string UpdateScript = """
        local current = redis.call('GET', KEYS[1]) or redis.call('GET', KEYS[3])

        if not current then
            return {2, ''}
        end

        local session = cjson.decode(current)
        local hasOperation = ARGV[3] ~= ''

        local updated = cjson.decode(ARGV[2])

        if updated.id ~= session.id
            or updated.type ~= session.type
            or updated.puzzleId ~= session.puzzleId
            or updated.userId ~= session.userId
            or updated.clientId ~= session.clientId
            or updated.countryCode ~= session.countryCode
            or updated.puzzleDate ~= session.puzzleDate
            or updated.startedAtUtc ~= session.startedAtUtc
            or updated.deadlineUtc ~= session.deadlineUtc
            or updated.createdAtUtc ~= session.createdAtUtc then
            return {4, ''}
        end

        local operationsType =
            redis.call('TYPE', KEYS[2]).ok

        if operationsType ~= 'none'
            and operationsType ~= 'hash' then
            return redis.error_reply(
                'Invalid operations key type')
        end

        if hasOperation then
            local previous = redis.call(
                'HGET',
                KEYS[2],
                ARGV[3]
            )

            if previous then
                local record = cjson.decode(previous)

                if record.requestFingerprint ~= ARGV[4] then
                    return {6, ''}
                end

                return {5, previous}
            end
        end

        if session.version ~= tonumber(ARGV[1]) then
            return {3, ''}
        end

        local gameplay = session.status == 1
            and (updated.status == 1 or updated.status == 2 or updated.status == 3)
        local finalization = not hasOperation
            and (((session.status == 2 or session.status == 3) and updated.status == 4)
                or (session.status == 4 and updated.status == 5))

        if not gameplay and not finalization then
            return {4, ''}
        end

        if updated.version ~= session.version + 1 then
            return {3, ''}
        end

        if updated.currentMoveIndex < session.currentMoveIndex
            or updated.wrongMoves < session.wrongMoves then
            return {4, ''}
        end

        if session.usedHint and not updated.usedHint then
            return {4, ''}
        end

        local oldHintCount = session.hintCount or 0
        local newHintCount = updated.hintCount or 0

        local oldHintIndex = session.lastHintMoveIndex
        local newHintIndex = updated.lastHintMoveIndex

        if oldHintIndex == cjson.null then
            oldHintIndex = nil
        end

        if newHintIndex == cjson.null then
            newHintIndex = nil
        end

        if session.usedHint == true and oldHintCount == 0 then
            oldHintCount = 1

            if session.status == 1 and oldHintIndex == nil then
                oldHintIndex = session.currentMoveIndex
            end
        end

        if type(newHintCount) ~= 'number'
            or newHintCount < 0
            or newHintCount ~= math.floor(newHintCount) then
            return {4, ''}
        end

        if newHintCount < oldHintCount
            or newHintCount > oldHintCount + 1 then
            return {4, ''}
        end

        if newHintCount > oldHintCount then
            if not hasOperation
                or tonumber(ARGV[9]) ~= 2
                or session.status ~= 1
                or oldHintIndex == session.currentMoveIndex
                or newHintIndex ~= session.currentMoveIndex
                or updated.currentMoveIndex ~= session.currentMoveIndex
                or updated.wrongMoves ~= session.wrongMoves
                or not updated.usedHint then
                return {4, ''}
            end
        elseif newHintIndex ~= oldHintIndex then
            return {4, ''}
        end

        if newHintCount > 0 and not updated.usedHint then
            return {4, ''}
        end

        if session.isScoreDepleted == true
            and updated.isScoreDepleted ~= true then
            return {4, ''}
        end

        if updated.isScoreDepleted == true then
            if updated.status == 1
                or updated.completedScore ~= 0 then
                return {4, ''}
            end
        end

        if updated.status == 1
            and updated.expiresAtUtc ~= session.expiresAtUtc then
            return {4, ''}
        end

        local ttl = redis.call('PTTL', KEYS[1])

        if updated.status == 1 and ttl <= 0 then
            return {4, ''}
        end

        if hasOperation then
            local maxOperations = tonumber(ARGV[6])
            local maxResponseBytes = tonumber(ARGV[7])

            local operationCount = redis.call(
                'HLEN',
                KEYS[2]
            )

            if operationCount >= maxOperations then
                return {7, ''}
            end

            local operationRecord = cjson.decode(ARGV[5])

            if operationRecord.requestFingerprint ~= ARGV[4]
                or operationRecord.appliedVersion ~= updated.version then
                return {4, ''}
            end

            if type(operationRecord.responseJson) ~= 'string' then
                return {4, ''}
            end

            if string.len(operationRecord.responseJson)
                > maxResponseBytes then
                return {8, ''}
            end
        end

        if updated.status == 1 then
            redis.call(
                'SET',
                KEYS[1],
                ARGV[2],
                'KEEPTTL'
            )
        elseif updated.status == 5 then
            redis.call('SET', KEYS[1], ARGV[2], 'PX', ARGV[8])
        else
            redis.call(
                'SET',
                KEYS[1],
                ARGV[2]
            )
        end

        if hasOperation then
            redis.call(
                'HSET',
                KEYS[2],
                ARGV[3],
                ARGV[5]
            )
        end

        if updated.status == 1 then
            if redis.call('EXISTS', KEYS[2]) == 1 then
                redis.call('PEXPIRE', KEYS[2], ttl)
            end
        elseif updated.status == 5 then
            redis.call('PEXPIRE', KEYS[2], ARGV[8])
        else
            redis.call('PERSIST', KEYS[2])
        end

        if updated.status == 5 then
            redis.call('DEL', KEYS[3])
        elseif updated.status ~= 1 then
            redis.call('SET', KEYS[3], ARGV[2])
        end

        if hasOperation then
            return {1, ARGV[5]}
        end

        return {1, ''}
        """;

}
