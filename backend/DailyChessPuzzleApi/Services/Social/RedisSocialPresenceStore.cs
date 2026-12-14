using DailyChessPuzzleApi.Models.Social;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class RedisSocialPresenceStore(
    IConnectionMultiplexer redis,
    IOptions<GameSessionSettings> gameOptions,
    IOptions<SocialSettings> socialOptions)
    : ISocialPresenceStore
{
    private readonly IDatabase _database =
        redis.GetDatabase();

    private readonly string _prefix =
        gameOptions.Value.KeyPrefix;

    private readonly long _ttlMilliseconds =
        checked(socialOptions.Value.PresenceTtlSeconds
            * 1000L);

    private static readonly long LastSeenTtlMilliseconds =
        (long)TimeSpan.FromDays(90).TotalMilliseconds;

    public async Task HeartbeatAsync(
        int userId,
        string connectionId)
    {
        ValidateConnection(connectionId);

        await _database.ScriptEvaluateAsync(
            SocialPresenceRedisScripts.Heartbeat,
            GetKeys(userId),
            [
                connectionId,
                _ttlMilliseconds,
                LastSeenTtlMilliseconds
            ]);
    }

    public async Task DisconnectAsync(
        int userId,
        string connectionId)
    {
        ValidateConnection(connectionId);

        await _database.ScriptEvaluateAsync(
            SocialPresenceRedisScripts.Disconnect,
            GetKeys(userId),
            [
                connectionId,
                LastSeenTtlMilliseconds
            ]);
    }

    public async Task SetInGameAsync(
        int userId,
        string connectionId,
        bool inGame)
    {
        ValidateConnection(connectionId);

        await _database.ScriptEvaluateAsync(
            SocialPresenceRedisScripts.SetInGame,
            GetKeys(userId),
            [
                connectionId,
                inGame ? 1 : 0,
                _ttlMilliseconds
            ]);
    }

    public async Task<SocialPresenceSnapshot> GetAsync(
        int userId)
    {
        var result = await _database.ScriptEvaluateAsync(
            SocialPresenceRedisScripts.Get,
            GetKeys(userId));

        var values = (RedisResult[])result!;

        var status = (SocialPresenceStatus)
            (int)values[0];

        DateTime? lastSeen = null;

        if (long.TryParse(
                values[1].ToString(),
                out var milliseconds) &&
            milliseconds > 0)
        {
            lastSeen = DateTimeOffset
                .FromUnixTimeMilliseconds(milliseconds)
                .UtcDateTime;
        }

        return new SocialPresenceSnapshot(
            status, lastSeen);
    }

    private RedisKey[] GetKeys(int userId)
    {
        return
        [
            SocialPresenceRedisKeys.Connections(
                _prefix, userId),

            SocialPresenceRedisKeys.GameConnections(
                _prefix, userId),

            SocialPresenceRedisKeys.LastSeen(
                _prefix, userId)
        ];
    }

    private static void ValidateConnection(
        string connectionId)
    {
        if (string.IsNullOrWhiteSpace(connectionId) ||
            connectionId.Length > 256)
        {
            throw new ArgumentException(
                "Invalid connection ID.",
                nameof(connectionId));
        }
    }
}