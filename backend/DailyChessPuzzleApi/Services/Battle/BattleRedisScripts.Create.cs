namespace DailyChessPuzzleApi.Services.Battle;

internal static partial class BattleRedisScripts
{
    internal const string Create = """
        if redis.call('EXISTS', KEYS[1]) == 1 then
            return 3
        end

        if redis.call('EXISTS', KEYS[2]) == 1
            or redis.call('EXISTS', KEYS[3]) == 1 then
            return 11
        end

        local session = cjson.decode(ARGV[1])

        if session.version ~= 0
            or session.isFinalized
            or (session.status ~= 1 and session.status ~= 2)
            or session.playerA.userId == session.playerB.userId then
            return 4
        end

        redis.call('SET', KEYS[1], ARGV[1])
        redis.call('SET', KEYS[2], ARGV[2])
        redis.call('SET', KEYS[3], ARGV[2])
        redis.call('SADD', KEYS[4], ARGV[2])

        return 1
        """;
}