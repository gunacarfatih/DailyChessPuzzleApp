using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class RedisBattleHeartbeatStore(
    IConnectionMultiplexer redis,
    IOptions<GameSessionSettings> settings)
    : IBattleHeartbeatStore
{
    private readonly IDatabase database =
        redis.GetDatabase();

    private RedisKey GetKey(
        Guid matchId,
        int userId)
    {
        return
            $"{settings.Value.KeyPrefix}:battle:{{battle}}" +
            $":heartbeat:{matchId:N}:{userId}";
    }

    public async Task TouchAsync(
        Guid matchId,
        int userId,
        string connectionId,
        CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();

        ArgumentException.ThrowIfNullOrWhiteSpace(
            connectionId);

        await database.ScriptEvaluateAsync(
            BattleHeartbeatScripts.Touch,
            new RedisKey[]
            {
                GetKey(matchId, userId)
            },
            new RedisValue[]
            {
                connectionId,
                BattleHeartbeatRules.LeaseSeconds * 1000,
                BattleHeartbeatRules.StorageTtlSeconds
            });
    }

    public async Task RemoveAsync(
        Guid matchId,
        int userId,
        string connectionId,
        CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();

        await database.SortedSetRemoveAsync(
            GetKey(matchId, userId),
            connectionId);
    }

    public async Task<bool> IsConnectedAsync(
        Guid matchId,
        int userId,
        CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();

        var result = await database.ScriptEvaluateAsync(
            BattleHeartbeatScripts.IsConnected,
            new RedisKey[]
            {
                GetKey(matchId, userId)
            });

        return (long)result > 0;
    }
}