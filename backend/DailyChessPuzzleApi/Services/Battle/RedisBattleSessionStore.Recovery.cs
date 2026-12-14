using DailyChessPuzzleApi.Models.Battle;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class RedisBattleSessionStore
{
    public async Task<bool> TryDiscardStaleSessionAsync(
        BattleSession session,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(session);
        cancellationToken.ThrowIfCancellationRequested();

        const string script = """
            local raw = redis.call('GET', KEYS[1])

            if not raw then
                return 0
            end

            local current = cjson.decode(raw)

            if current.version ~= tonumber(ARGV[2]) then
                return 0
            end

            if current.playerA.userId ~= tonumber(ARGV[3]) or
               current.playerB.userId ~= tonumber(ARGV[4]) then
                return 0
            end

            if current.isFinalized then
                return 0
            end

            if current.status ~= 1 and current.status ~= 2 then
                return 0
            end

            if redis.call('GET', KEYS[2]) == ARGV[1] then
                redis.call('DEL', KEYS[2])
            end

            if redis.call('GET', KEYS[3]) == ARGV[1] then
                redis.call('DEL', KEYS[3])
            end

            redis.call('DEL', KEYS[1])
            redis.call('DEL', KEYS[4])
            redis.call('SREM', KEYS[5], ARGV[1])

            return 1
            """;

        var result = await _database.ScriptEvaluateAsync(
            script,
            [
                BattleRedisKeys.Session(_prefix, session.Id),
                BattleRedisKeys.Player(
                    _prefix, session.PlayerA.UserId),
                BattleRedisKeys.Player(
                    _prefix, session.PlayerB.UserId),
                BattleRedisKeys.Operations(_prefix, session.Id),
                BattleRedisKeys.Recoverable(_prefix)
            ],
            [
                session.Id.ToString("N"),
                session.Version,
                session.PlayerA.UserId,
                session.PlayerB.UserId
            ]);

        return (int)result == 1;
    }
}