using System.Runtime.CompilerServices;
using System.Text.Json;
using DailyChessPuzzleApi.Models.Rush;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Rush;

public sealed class RedisRushSessionStore : IRushSessionStore
{
    private readonly IConnectionMultiplexer _redis;
    private readonly IDatabase _database;
    private readonly GameSessionSettings _settings;

    private static readonly JsonSerializerOptions JsonOptions =
        new(JsonSerializerDefaults.Web);

    public RedisRushSessionStore(
        IConnectionMultiplexer redis,
        IOptions<GameSessionSettings> settings)
    {
        _redis = redis;
        _database = redis.GetDatabase();
        _settings = settings.Value;
    }

    public async Task<bool> CreateAsync(RushSession session)
    {
        ArgumentNullException.ThrowIfNull(session);

        if (session.Id == Guid.Empty ||
            session.Version != 0 ||
            session.Status != RushSessionStatus.Active ||
            session.IsFinalized ||
            session.DeadlineUtc <= session.StartedAtUtc ||
            session.Score != 0 ||
            session.WrongMoves != 0 ||
            session.CurrentPuzzleId <= 0 ||
            session.CurrentMoveIndex != 1 ||
            session.UsedPuzzleIds.Count != 1 ||
            session.UsedPuzzleIds[0] != session.CurrentPuzzleId ||
            (session.UserId == null &&
                string.IsNullOrWhiteSpace(session.ClientId)))
        {
            throw new ArgumentException("Invalid Rush session.");
        }

        session.DeadlineUnixMilliseconds =
            new DateTimeOffset(session.DeadlineUtc)
                .ToUnixTimeMilliseconds();

        var result = await _database.ScriptEvaluateAsync(
            RushRedisScripts.Create,
            new RedisKey[]
            {
                RushRedisKeys.Session(
                    _settings.KeyPrefix, session.Id),
                RushRedisKeys.Owner(
                    _settings.KeyPrefix,
                    session.UserId,
                    session.ClientId)
            },
            new RedisValue[]
            {
                JsonSerializer.Serialize(session, JsonOptions),
                session.Id.ToString("N")
            });

        return (int)result == 1;
    }

    public async Task<RushSession?> GetActiveAsync(
        int? userId,
        string? clientId)
    {
        if (!userId.HasValue &&
            string.IsNullOrWhiteSpace(clientId))
        {
            return null;
        }

        var ownerKey = RushRedisKeys.Owner(
            _settings.KeyPrefix,
            userId,
            clientId);

        var owner = await _database.StringGetAsync(ownerKey);

        if (owner.IsNull ||
            !Guid.TryParseExact(
                owner.ToString(), "N", out var sessionId))
        {
            return null;
        }

        var session = await GetAsync(sessionId);

        if (session == null)
        {
            // Release only this dangling pointer. A concurrent start may own it now.
            var transaction = _database.CreateTransaction();
            transaction.AddCondition(Condition.StringEqual(ownerKey, owner));
            transaction.AddCondition(Condition.KeyNotExists(
                RushRedisKeys.Session(_settings.KeyPrefix, sessionId)));
            _ = transaction.KeyDeleteAsync(ownerKey);
            await transaction.ExecuteAsync();
            return null;
        }

        if (session.Status != RushSessionStatus.Active ||
            session.IsFinalized ||
            session.UserId != userId ||
            (!userId.HasValue &&
                !string.Equals(
                    session.ClientId,
                    clientId,
                    StringComparison.Ordinal)))
        {
            return null;
        }

        if (session.DeadlineUtc <= DateTime.UtcNow)
            return null;

        var currentOwner =
            await _database.StringGetAsync(ownerKey);

        if (currentOwner != owner)
            return null;

        return session;
    }

    public async Task<RushSession?> GetAsync(Guid sessionId)
    {
        var value = await _database.StringGetAsync(
            RushRedisKeys.Session(_settings.KeyPrefix, sessionId));

        return value.IsNull
            ? null
            : JsonSerializer.Deserialize<RushSession>(
                value.ToString(), JsonOptions)
                ?? throw new InvalidOperationException(
                    "Invalid Rush session data.");
    }

    public async Task<RushOperationRecord?> GetOperationAsync(
        Guid sessionId,
        Guid operationId)
    {
        var value = await _database.HashGetAsync(
            RushRedisKeys.Operations(
                _settings.KeyPrefix, sessionId),
            operationId.ToString("N"));

        return value.IsNull
            ? null
            : JsonSerializer.Deserialize<RushOperationRecord>(
                value.ToString(), JsonOptions)
                ?? throw new InvalidOperationException(
                    "Invalid Rush operation data.");
    }

    public async Task<RushStoreResult> TryUpdateAsync(
        RushSession session,
        long expectedVersion,
        RushOperationRecord? operation = null)
    {
        ArgumentNullException.ThrowIfNull(session);

        if (expectedVersion < 0 ||
            expectedVersion >= 9_007_199_254_740_991L)
        {
            throw new ArgumentOutOfRangeException(
                nameof(expectedVersion));
        }

        if (session.Version != expectedVersion)
            return new(RushUpdateResult.VersionConflict);

        if (operation is not null &&
            (operation.OperationId == Guid.Empty ||
             string.IsNullOrWhiteSpace(operation.Fingerprint) ||
             operation.AppliedVersion != expectedVersion + 1))
        {
            throw new ArgumentException("Invalid Rush operation.");
        }

        var updated = JsonSerializer.Deserialize<RushSession>(
            JsonSerializer.Serialize(session, JsonOptions),
            JsonOptions)!;

        updated.Version = expectedVersion + 1;

        var operationJson = operation is null
            ? string.Empty
            : JsonSerializer.Serialize(operation, JsonOptions);

        var raw = await _database.ScriptEvaluateAsync(
            RushRedisScripts.Update,
            new RedisKey[]
            {
                RushRedisKeys.Session(
                    _settings.KeyPrefix, session.Id),
                RushRedisKeys.Operations(
                    _settings.KeyPrefix, session.Id),
                RushRedisKeys.Owner(
                    _settings.KeyPrefix,
                    session.UserId,
                    session.ClientId)
            },
            new RedisValue[]
            {
                expectedVersion,
                JsonSerializer.Serialize(updated, JsonOptions),
                operation?.OperationId.ToString("N") ?? "",
                operation?.Fingerprint ?? "",
                operationJson,
                _settings.MaxOperationsPerSession,
                _settings.MaxOperationResponseBytes,
                (long)TimeSpan.FromHours(
                    _settings.FinalizedSessionTtlHours)
                    .TotalMilliseconds,
                session.Id.ToString("N")
            });

        var values = (RedisResult[]?)raw
            ?? throw new InvalidOperationException(
                "Invalid Rush Redis response.");

        if (values.Length != 2)
            throw new InvalidOperationException(
                "Invalid Rush Redis response length.");

        var result = (RushUpdateResult)(int)values[0];

        if (!Enum.IsDefined(result))
            throw new InvalidOperationException(
                "Unknown Rush update result.");

        if (result == RushUpdateResult.Success)
            session.Version = updated.Version;

        string? recordJson = (string?)values[1];

        var record = string.IsNullOrWhiteSpace(recordJson)
            ? null
            : JsonSerializer.Deserialize<RushOperationRecord>(
                recordJson, JsonOptions);

        return new RushStoreResult(result, record);
    }

    public async IAsyncEnumerable<RushSession> GetRecoverableAsync(
        [EnumeratorCancellation]
        CancellationToken cancellationToken = default)
    {
        foreach (var endpoint in _redis.GetEndPoints())
        {
            cancellationToken.ThrowIfCancellationRequested();

            var server = _redis.GetServer(endpoint);

            if (!server.IsConnected || server.IsReplica)
                continue;

            await foreach (var key in server.KeysAsync(
                _database.Database,
                RushRedisKeys.SessionPattern(_settings.KeyPrefix))
                .WithCancellation(cancellationToken))
            {
                var raw = await _database.StringGetAsync(key)
                    .WaitAsync(cancellationToken);

                if (raw.IsNull)
                    continue;

                var session =
                    JsonSerializer.Deserialize<RushSession>(
                        raw.ToString(), JsonOptions);

                if (session is not null &&
                    !session.IsFinalized &&
                    (session.Status != RushSessionStatus.Active ||
                     session.DeadlineUtc <= DateTime.UtcNow))
                {
                    yield return session;
                }
            }
        }
    }
}