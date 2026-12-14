using System.Runtime.CompilerServices;
using System.Text.Json;
using DailyChessPuzzleApi.Models.Practice;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Practice;

public sealed class RedisPracticeAttemptRecovery(
    IConnectionMultiplexer redis,
    IOptions<GameSessionSettings> gameOptions,
    IOptions<PracticeSettings> practiceOptions)
    : IPracticeAttemptRecovery
{
    private readonly IDatabase _database = redis.GetDatabase();

    private readonly GameSessionSettings _game =
        gameOptions.Value;

    private readonly PracticeSettings _practice =
        practiceOptions.Value;

    private static readonly JsonSerializerOptions JsonOptions =
        new(JsonSerializerDefaults.Web);

    public async IAsyncEnumerable<PracticeSession> GetPendingAsync(
        [EnumeratorCancellation]
        CancellationToken cancellationToken = default)
    {
        var prefix = _game.KeyPrefix
            .Replace("\\", "\\\\")
            .Replace("*", "\\*")
            .Replace("?", "\\?")
            .Replace("[", "\\[")
            .Replace("]", "\\]");

        var pattern =
            $"{prefix}:practice:{{practice}}:*:session";

        foreach (var endpoint in redis.GetEndPoints())
        {
            cancellationToken.ThrowIfCancellationRequested();

            var server = redis.GetServer(endpoint);

            if (!server.IsConnected || server.IsReplica)
                continue;

            await foreach (var key in server.KeysAsync(
                _database.Database,
                pattern).WithCancellation(cancellationToken))
            {
                var value = await _database.StringGetAsync(key);

                if (value.IsNull)
                    continue;

                var session =
                    JsonSerializer.Deserialize<PracticeSession>(
                        value.ToString(), JsonOptions);

                if (session is not null &&
                    session.PendingAttempts.Count > 0)
                {
                    yield return session;
                }
            }
        }
    }

    public async Task AcknowledgeAsync(
        Guid sessionId,
        IReadOnlyCollection<Guid> attemptIds)
    {
        if (attemptIds.Count == 0)
            return;

        await _database.ScriptEvaluateAsync(
            PracticeRecoveryScripts.Acknowledge,
            new RedisKey[]
            {
                PracticeRedisKeys.Session(
                    _game.KeyPrefix,
                    sessionId)
            },
            new RedisValue[]
            {
                JsonSerializer.Serialize(
                    attemptIds, JsonOptions),

                (long)TimeSpan.FromHours(
                    _practice.SessionIdleTtlHours)
                    .TotalMilliseconds,

                (long)TimeSpan.FromHours(
                    _practice.CompletedSessionTtlHours)
                    .TotalMilliseconds
            });
    }
}