using System.Globalization;
using System.Text.Json;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class RedisBattleQueueStore(
    IConnectionMultiplexer redis,
    IOptions<GameSessionSettings> gameSettings,
    IOptions<BattleSettings> battleSettings)
    : IBattleQueueStore
{
    private readonly IDatabase _database =
        redis.GetDatabase();

    private readonly string _prefix =
        gameSettings.Value.KeyPrefix;

    private static readonly JsonSerializerOptions Json =
        new(JsonSerializerDefaults.Web);

    private static string UserKey(int userId)
        => userId.ToString(CultureInfo.InvariantCulture);

    public async Task<BattleQueueResult> EnqueueAsync(
        int userId,
        int rating,
        int durationSeconds,
        CancellationToken cancellationToken = default)
    {
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(
            userId);

        ArgumentOutOfRangeException.ThrowIfNegative(
            rating);

        if (!battleSettings.Value.AllowedDurationSeconds
            .Contains(durationSeconds))
        {
            throw new ArgumentOutOfRangeException(
                nameof(durationSeconds));
        }

        cancellationToken.ThrowIfCancellationRequested();

        var entry = new BattleQueueEntry(
            Guid.NewGuid(),
            userId,
            rating,
            durationSeconds,
            DateTime.UtcNow);

        var result = await _database.ScriptEvaluateAsync(
            BattleQueueScripts.Enqueue,
            [
                BattleRedisKeys.Player(_prefix, userId),
                BattleRedisKeys.QueueTicket(_prefix, userId),
                BattleRedisKeys.Queue(_prefix, durationSeconds)
            ],
            [
                JsonSerializer.Serialize(entry, Json),
                UserKey(userId)
            ]);

        var values = (RedisResult[])result!;

        var status = (BattleQueueStatus)(int)values[0];

        var returnedEntry =
            status is BattleQueueStatus.Queued
                or BattleQueueStatus.AlreadyQueued
            ? JsonSerializer.Deserialize<BattleQueueEntry>(
                values[1].ToString(), Json)
            : null;

        return new BattleQueueResult(
            status,
            returnedEntry);
    }

    public async Task<BattleQueueEntry?> GetAsync(
        int userId,
        CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();

        var value = await _database.StringGetAsync(
            BattleRedisKeys.QueueTicket(_prefix, userId));

        return value.IsNull
            ? null
            : JsonSerializer.Deserialize<BattleQueueEntry>(
                value.ToString(), Json);
    }

    public async Task<BattleQueueStatus> CancelAsync(
        int userId,
        Guid ticketId,
        CancellationToken cancellationToken = default)
    {
        var entry = await GetAsync(
            userId,
            cancellationToken);

        if (entry is null)
            return BattleQueueStatus.NotFound;

        var result = await _database.ScriptEvaluateAsync(
            BattleQueueScripts.Cancel,
            [
                BattleRedisKeys.QueueTicket(_prefix, userId),
                BattleRedisKeys.Queue(
                    _prefix, entry.DurationSeconds)
            ],
            [
                ticketId.ToString("D"),
                UserKey(userId)
            ]);

        return (BattleQueueStatus)(int)result;
    }
}