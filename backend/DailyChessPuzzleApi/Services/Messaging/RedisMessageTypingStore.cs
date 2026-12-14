using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class RedisMessageTypingStore(
    IConnectionMultiplexer redis,
    IOptions<GameSessionSettings> sessionOptions,
    IOptions<MessagingSettings> messagingOptions)
    : IMessageTypingStore
{
    private const string SetTypingScript = """
        if redis.call('EXISTS', KEYS[1]) == 1 then
            redis.call('PEXPIRE', KEYS[1], ARGV[1])
            return 0
        end

        redis.call('SET', KEYS[1], '1', 'PX', ARGV[1])
        return 1
        """;

    public async Task<bool> SetAsync(
        Guid conversationId,
        int userId,
        bool isTyping)
    {
        var database = redis.GetDatabase();

        var key = MessagingRedisKeys.Typing(
            sessionOptions.Value.KeyPrefix,
            conversationId,
            userId);

        if (!isTyping)
        {
            return await database.KeyDeleteAsync(key);
        }

        var ttl = checked(
            messagingOptions.Value.TypingIndicatorTtlSeconds
            * 1000L);

        var result = await database.ScriptEvaluateAsync(
            SetTypingScript,
            new RedisKey[] { key },
            new RedisValue[] { ttl });

        return (long)result == 1;
    }

    public Task<bool> GetAsync(
        Guid conversationId,
        int userId)
    {
        var key = MessagingRedisKeys.Typing(
            sessionOptions.Value.KeyPrefix,
            conversationId,
            userId);

        return redis.GetDatabase().KeyExistsAsync(key);
    }
}