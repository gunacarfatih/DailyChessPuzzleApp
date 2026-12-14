using System.Text.Json;
using DailyChessPuzzleApi.Models.Practice;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Practice;

public sealed class RedisPracticeSessionStore(
    IConnectionMultiplexer redis,
    IOptions<GameSessionSettings> gameOptions,
    IOptions<PracticeSettings> practiceOptions)
    : IPracticeSessionStore
{
    private readonly IDatabase _database = redis.GetDatabase();

    private readonly GameSessionSettings _gameSettings =
        gameOptions.Value;

    private readonly PracticeSettings _settings =
        practiceOptions.Value;

    private static readonly JsonSerializerOptions JsonOptions =
        new(JsonSerializerDefaults.Web);

    private long IdleMilliseconds =>
        (long)TimeSpan.FromHours(
            _settings.SessionIdleTtlHours).TotalMilliseconds;

    private long CompletedMilliseconds =>
        (long)TimeSpan.FromHours(
            _settings.CompletedSessionTtlHours).TotalMilliseconds;

    public async Task<bool> CreateAsync(PracticeSession session)
    {
        ArgumentNullException.ThrowIfNull(session);

        if (session.Id == Guid.Empty ||
            session.Version != 0 ||
            session.Status != PracticeSessionStatus.Active ||
            session.CurrentPuzzleId <= 0 ||
            session.CurrentMoveIndex != 1 ||
            session.CurrentOutcome != null ||
            session.CompletedAtUtc != null ||
            session.UsedPuzzleIds.Count != 1 ||
            session.UsedPuzzleIds[0] != session.CurrentPuzzleId ||
            (session.UserId.HasValue && session.UserId.Value <= 0) ||
            (!session.UserId.HasValue &&
                string.IsNullOrWhiteSpace(session.ClientId)))
        {
            throw new ArgumentException(
                "Invalid Practice session.");
        }

        var result = await _database.ScriptEvaluateAsync(
            PracticeRedisScripts.Create,
            new RedisKey[]
            {
                PracticeRedisKeys.Session(
                    _gameSettings.KeyPrefix, session.Id),

                PracticeRedisKeys.Owner(
                    _gameSettings.KeyPrefix,
                    session.UserId,
                    session.ClientId)
            },
            new RedisValue[]
            {
                JsonSerializer.Serialize(session, JsonOptions),
                session.Id.ToString("N"),
                IdleMilliseconds
            });

        return (int)result == 1;
    }

    public async Task<PracticeSession?> GetAsync(Guid sessionId)
    {
        var value = await _database.StringGetAsync(
            PracticeRedisKeys.Session(
                _gameSettings.KeyPrefix, sessionId));

        return value.IsNull
            ? null
            : JsonSerializer.Deserialize<PracticeSession>(
                value.ToString(), JsonOptions)
                ?? throw new InvalidOperationException(
                    "Invalid Practice session data.");
    }

    public async Task<PracticeSession?> GetActiveAsync(
        int? userId,
        string? clientId)
    {
        if (!userId.HasValue &&
            string.IsNullOrWhiteSpace(clientId))
        {
            return null;
        }

        var ownerKey = PracticeRedisKeys.Owner(
            _gameSettings.KeyPrefix, userId, clientId);

        var owner = await _database.StringGetAsync(ownerKey);

        if (owner.IsNull ||
            !Guid.TryParseExact(
                owner.ToString(), "N", out var sessionId))
        {
            return null;
        }

        var session = await GetAsync(sessionId);

        if (session == null ||
            session.Status != PracticeSessionStatus.Active ||
            session.UserId != userId ||
            (!userId.HasValue &&
                !string.Equals(
                    session.ClientId,
                    clientId,
                    StringComparison.Ordinal)))
        {
            return null;
        }

        var currentOwner =
            await _database.StringGetAsync(ownerKey);

        return currentOwner == owner ? session : null;
    }

    public async Task<PracticeOperationRecord?> GetOperationAsync(
        Guid sessionId,
        Guid operationId)
    {
        var value = await _database.StringGetAsync(
            PracticeRedisKeys.Operation(
                _gameSettings.KeyPrefix,
                sessionId,
                operationId));

        return value.IsNull
            ? null
            : JsonSerializer.Deserialize<PracticeOperationRecord>(
                value.ToString(), JsonOptions)
                ?? throw new InvalidOperationException(
                    "Invalid Practice operation data.");
    }

    public async Task<PracticeStoreResult> TryUpdateAsync(
        PracticeSession session,
        long expectedVersion,
        PracticeOperationRecord operation)
    {
        ArgumentNullException.ThrowIfNull(session);
        ArgumentNullException.ThrowIfNull(operation);

        if (expectedVersion < 0 ||
            expectedVersion >= 9_007_199_254_740_991L)
        {
            throw new ArgumentOutOfRangeException(
                nameof(expectedVersion));
        }

        if (session.Version != expectedVersion)
            return new(PracticeUpdateResult.VersionConflict);

        if (operation.OperationId == Guid.Empty ||
            string.IsNullOrWhiteSpace(operation.Fingerprint) ||
            operation.AppliedVersion != expectedVersion + 1)
        {
            throw new ArgumentException(
                "Invalid Practice operation.");
        }

        var updated = JsonSerializer.Deserialize<PracticeSession>(
            JsonSerializer.Serialize(session, JsonOptions),
            JsonOptions)!;

        updated.Version = expectedVersion + 1;

        var raw = await _database.ScriptEvaluateAsync(
            PracticeRedisScripts.Update,
            new RedisKey[]
            {
                PracticeRedisKeys.Session(
                    _gameSettings.KeyPrefix, session.Id),

                PracticeRedisKeys.Operation(
                    _gameSettings.KeyPrefix,
                    session.Id,
                    operation.OperationId),

                PracticeRedisKeys.Owner(
                    _gameSettings.KeyPrefix,
                    session.UserId,
                    session.ClientId)
            },
            new RedisValue[]
            {
                expectedVersion,
                JsonSerializer.Serialize(updated, JsonOptions),
                JsonSerializer.Serialize(operation, JsonOptions),
                session.Id.ToString("N"),
                IdleMilliseconds,
                CompletedMilliseconds,
                _gameSettings.MaxOperationResponseBytes
            });

        var values = (RedisResult[]?)raw
            ?? throw new InvalidOperationException(
                "Invalid Practice Redis response.");

        if (values.Length != 2)
            throw new InvalidOperationException(
                "Invalid Practice Redis response length.");

        var result = (PracticeUpdateResult)(int)values[0];

        if (!Enum.IsDefined(result))
            throw new InvalidOperationException(
                "Unknown Practice update result.");

        if (result == PracticeUpdateResult.Success)
            session.Version = updated.Version;

        var recordJson = (string?)values[1];

        var record = string.IsNullOrWhiteSpace(recordJson)
            ? null
            : JsonSerializer.Deserialize<PracticeOperationRecord>(
                recordJson, JsonOptions);

        return new PracticeStoreResult(result, record);
    }
}