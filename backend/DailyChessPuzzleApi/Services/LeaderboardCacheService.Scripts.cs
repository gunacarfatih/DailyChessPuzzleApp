
using System.Globalization;
using DailyChessPuzzleApi.Services.Interfaces;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services
{
    public partial class LeaderboardCacheService
    {
        // Skor, üye Hash'i, revision Hash'i ve günlük versiyon
        // tek Lua Script çalıştırmasıyla güncellenir.
        private const string UpdateScoreScript = """
            local currentRevision = redis.call('HGET', KEYS[3], ARGV[1])
            local incomingRevision = tonumber(ARGV[4])

            if currentRevision and incomingRevision <= tonumber(currentRevision) then
                return 0
            end

            local oldMember = redis.call('HGET', KEYS[2], ARGV[1])

            if oldMember then
                redis.call('ZREM', KEYS[1], oldMember)
            end

            redis.call('ZADD', KEYS[1], ARGV[3], ARGV[2])
            redis.call('HSET', KEYS[2], ARGV[1], ARGV[2])
            redis.call('HSET', KEYS[3], ARGV[1], ARGV[4])

            if #KEYS >= 4 then
                redis.call('INCR', KEYS[4])
            end

            return 1
            """;

        // Bir kullanıcıyı leaderboard'dan revision kontrolüyle
        // atomik olarak siler.
        // Revision kaydı tombstone olarak tutulur.
        private const string RemoveScoreScript = """
            local currentRevision = redis.call('HGET', KEYS[3], ARGV[1])
            local incomingRevision = tonumber(ARGV[2])

            if currentRevision and incomingRevision <= tonumber(currentRevision) then
                return 0
            end

            local oldMember = redis.call('HGET', KEYS[2], ARGV[1])

            if oldMember then
                redis.call('ZREM', KEYS[1], oldMember)
            end

            redis.call('HDEL', KEYS[2], ARGV[1])
            redis.call('HSET', KEYS[3], ARGV[1], ARGV[2])

            if #KEYS >= 4 then
                redis.call('INCR', KEYS[4])
            end

            return 1
            """;

        // Cache değiştirilirken mevcut cache'teki daha yeni
        // revision'ları korur.
        private const string ReplaceCacheScript = """
            local liveRevisions = redis.call('HGETALL', KEYS[3])

            for i = 1, #liveRevisions, 2 do
                local clientId = liveRevisions[i]
                local liveRevision = tonumber(liveRevisions[i + 1])

                local tempRevisionValue = redis.call('HGET', KEYS[6], clientId)
                local tempRevision = tempRevisionValue and tonumber(tempRevisionValue) or -1

                if liveRevision > tempRevision then
                    local liveMember = redis.call('HGET', KEYS[2], clientId)

                    if liveMember then
                        local liveScore = redis.call('ZSCORE', KEYS[1], liveMember)

                        if liveScore then
                            local oldTempMember = redis.call('HGET', KEYS[5], clientId)

                            if oldTempMember then
                                redis.call('ZREM', KEYS[4], oldTempMember)
                            end

                            redis.call('ZADD', KEYS[4], liveScore, liveMember)
                            redis.call('HSET', KEYS[5], clientId, liveMember)
                        end
                    else
                        -- Canlı revision var ancak üye yoksa
                        -- bu bir tombstone'dur.
                        local oldTempMember = redis.call('HGET', KEYS[5], clientId)

                        if oldTempMember then
                            redis.call('ZREM', KEYS[4], oldTempMember)
                            redis.call('HDEL', KEYS[5], clientId)
                        end
                    end

                    -- En yeni revision korunur.
                    redis.call('HSET', KEYS[6], clientId, liveRevision)
                end
            end

            redis.call('DEL', KEYS[1], KEYS[2], KEYS[3])

            if redis.call('EXISTS', KEYS[4]) == 1 then
                redis.call('RENAME', KEYS[4], KEYS[1])
            end

            if redis.call('EXISTS', KEYS[5]) == 1 then
                redis.call('RENAME', KEYS[5], KEYS[2])
            end

            if redis.call('EXISTS', KEYS[6]) == 1 then
                redis.call('RENAME', KEYS[6], KEYS[3])
            end

            local ttl = tonumber(ARGV[1])

            if ttl > 0 then
                redis.call('EXPIRE', KEYS[1], ttl)
                redis.call('EXPIRE', KEYS[2], ttl)
                redis.call('EXPIRE', KEYS[3], ttl)
            end

            if #KEYS >= 7 then
                redis.call('SET', KEYS[7], '1')
            end

            return 1
            """;

    }
}
