
using System.Runtime.CompilerServices;
using System.Text.Json;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Games;

public sealed class RedisGameSessionStore : IGameSessionStore
{
    private readonly IConnectionMultiplexer _redis;
    private readonly IDatabase _database;
    private readonly GameSessionSettings _settings;

    private static readonly JsonSerializerOptions JsonOptions =
        new(JsonSerializerDefaults.Web)
        {
            IgnoreReadOnlyProperties = true
        };

    private const string ReadOperationScript = """
        local current = redis.call('GET', KEYS[1]) or redis.call('GET', KEYS[3])

        if not current then
            return nil
        end

        local session = cjson.decode(current)
        local userId = tonumber(ARGV[2])

        if userId then
            if session.userId ~= userId then
                return nil
            end
        elseif session.userId ~= cjson.null or session.clientId ~= ARGV[3] then
            return nil
        end

        return redis.call('HGET', KEYS[2], ARGV[1])
        """;

    private const string UpdateScript = """
        local current = redis.call('GET', KEYS[1]) or redis.call('GET', KEYS[3])

        if not current then
            return {2, ''}
        end

        local session = cjson.decode(current)
        local hasOperation = ARGV[3] ~= ''

        local updated = cjson.decode(ARGV[2])

        if updated.id ~= session.id
            or updated.type ~= session.type
            or updated.puzzleId ~= session.puzzleId
            or updated.userId ~= session.userId
            or updated.clientId ~= session.clientId
            or updated.countryCode ~= session.countryCode
            or updated.puzzleDate ~= session.puzzleDate
            or updated.startedAtUtc ~= session.startedAtUtc
            or updated.deadlineUtc ~= session.deadlineUtc
            or updated.createdAtUtc ~= session.createdAtUtc then
            return {4, ''}
        end

        local operationsType =
            redis.call('TYPE', KEYS[2]).ok

        if operationsType ~= 'none'
            and operationsType ~= 'hash' then
            return redis.error_reply(
                'Invalid operations key type')
        end

        if hasOperation then
            local previous = redis.call(
                'HGET',
                KEYS[2],
                ARGV[3]
            )

            if previous then
                local record = cjson.decode(previous)

                if record.requestFingerprint ~= ARGV[4] then
                    return {6, ''}
                end

                return {5, previous}
            end
        end

        if session.version ~= tonumber(ARGV[1]) then
            return {3, ''}
        end

        local gameplay = session.status == 1
            and (updated.status == 1 or updated.status == 2 or updated.status == 3)
        local finalization = not hasOperation
            and (((session.status == 2 or session.status == 3) and updated.status == 4)
                or (session.status == 4 and updated.status == 5))

        if not gameplay and not finalization then
            return {4, ''}
        end

        if updated.version ~= session.version + 1 then
            return {3, ''}
        end

        if updated.currentMoveIndex < session.currentMoveIndex
            or updated.wrongMoves < session.wrongMoves then
            return {4, ''}
        end

        if session.usedHint and not updated.usedHint then
            return {4, ''}
        end

        local oldHintCount = session.hintCount or 0
        local newHintCount = updated.hintCount or 0

        local oldHintIndex = session.lastHintMoveIndex
        local newHintIndex = updated.lastHintMoveIndex

        if oldHintIndex == cjson.null then
            oldHintIndex = nil
        end

        if newHintIndex == cjson.null then
            newHintIndex = nil
        end

        if session.usedHint == true and oldHintCount == 0 then
            oldHintCount = 1

            if session.status == 1 and oldHintIndex == nil then
                oldHintIndex = session.currentMoveIndex
            end
        end

        if type(newHintCount) ~= 'number'
            or newHintCount < 0
            or newHintCount ~= math.floor(newHintCount) then
            return {4, ''}
        end

        if newHintCount < oldHintCount
            or newHintCount > oldHintCount + 1 then
            return {4, ''}
        end

        if newHintCount > oldHintCount then
            if not hasOperation
                or tonumber(ARGV[9]) ~= 2
                or session.status ~= 1
                or oldHintIndex == session.currentMoveIndex
                or newHintIndex ~= session.currentMoveIndex
                or updated.currentMoveIndex ~= session.currentMoveIndex
                or updated.wrongMoves ~= session.wrongMoves
                or not updated.usedHint then
                return {4, ''}
            end
        elseif newHintIndex ~= oldHintIndex then
            return {4, ''}
        end

        if newHintCount > 0 and not updated.usedHint then
            return {4, ''}
        end

        if session.isScoreDepleted == true
            and updated.isScoreDepleted ~= true then
            return {4, ''}
        end

        if updated.isScoreDepleted == true then
            if updated.status == 1
                or updated.completedScore ~= 0 then
                return {4, ''}
            end
        end

        if updated.status == 1
            and updated.expiresAtUtc ~= session.expiresAtUtc then
            return {4, ''}
        end

        local ttl = redis.call('PTTL', KEYS[1])

        if updated.status == 1 and ttl <= 0 then
            return {4, ''}
        end

        if hasOperation then
            local maxOperations = tonumber(ARGV[6])
            local maxResponseBytes = tonumber(ARGV[7])

            local operationCount = redis.call(
                'HLEN',
                KEYS[2]
            )

            if operationCount >= maxOperations then
                return {7, ''}
            end

            local operationRecord = cjson.decode(ARGV[5])

            if operationRecord.requestFingerprint ~= ARGV[4]
                or operationRecord.appliedVersion ~= updated.version then
                return {4, ''}
            end

            if type(operationRecord.responseJson) ~= 'string' then
                return {4, ''}
            end

            if string.len(operationRecord.responseJson)
                > maxResponseBytes then
                return {8, ''}
            end
        end

        if updated.status == 1 then
            redis.call(
                'SET',
                KEYS[1],
                ARGV[2],
                'KEEPTTL'
            )
        elseif updated.status == 5 then
            redis.call('SET', KEYS[1], ARGV[2], 'PX', ARGV[8])
        else
            redis.call(
                'SET',
                KEYS[1],
                ARGV[2]
            )
        end

        if hasOperation then
            redis.call(
                'HSET',
                KEYS[2],
                ARGV[3],
                ARGV[5]
            )
        end

        if updated.status == 1 then
            if redis.call('EXISTS', KEYS[2]) == 1 then
                redis.call('PEXPIRE', KEYS[2], ttl)
            end
        elseif updated.status == 5 then
            redis.call('PEXPIRE', KEYS[2], ARGV[8])
        else
            redis.call('PERSIST', KEYS[2])
        end

        if updated.status == 5 then
            redis.call('DEL', KEYS[3])
        elseif updated.status ~= 1 then
            redis.call('SET', KEYS[3], ARGV[2])
        end

        if hasOperation then
            return {1, ARGV[5]}
        end

        return {1, ''}
        """;

    public RedisGameSessionStore(
        IConnectionMultiplexer redis,
        IOptions<GameSessionSettings> settings)
    {
        _redis = redis;
        _database = redis.GetDatabase();
        _settings = settings.Value;
    }

    public async Task<GameSession?> GetAsync(
        GameSessionType type,
        int sessionId)
    {
        RedisKey key = GameSessionRedisKeys.Session(
            _settings.KeyPrefix,
            type,
            sessionId);

        RedisValue value =
            await _database.StringGetAsync(key);

        if (value.IsNull)
        {
            value = await _database.StringGetAsync(GameSessionRedisKeys.Unfinalized(_settings.KeyPrefix, type, sessionId));
            if (value.IsNull)
                return null;
        }

        return NormalizeLegacySession(
            JsonSerializer.Deserialize<GameSession>(
                value.ToString(), JsonOptions)
            ?? throw new InvalidOperationException(
                "Invalid game session data."));
    }

    public async IAsyncEnumerable<GameSession> GetUnfinalizedAsync(
        [EnumeratorCancellation] CancellationToken cancellationToken = default)
    {
        var pattern = GameSessionRedisKeys.UnfinalizedPattern(_settings.KeyPrefix);
        var activePattern = pattern.ToString().Replace(":unfinalized", "");
        foreach (var endpoint in _redis.GetEndPoints())
        {
            cancellationToken.ThrowIfCancellationRequested();
            var server = _redis.GetServer(endpoint);
            if (!server.IsConnected || server.IsReplica)
                continue;

            foreach (var scanPattern in new RedisValue[] { pattern, activePattern })
            {
            await foreach (var key in server.KeysAsync(_database.Database, scanPattern)
                .WithCancellation(cancellationToken))
            {
                var value = await _database.StringGetAsync(key).WaitAsync(cancellationToken);
                if (!value.IsNull)
                {
                    var session = JsonSerializer.Deserialize<GameSession>(value.ToString(), JsonOptions)
                        ?? throw new InvalidOperationException("Invalid Redis finalization data.");

                    session = NormalizeLegacySession(session);

                    if (scanPattern == activePattern)
                    {
                        if (session.Status == GameSessionStatus.Active)
                            yield return session;
                    }
                    else if (session.Status != GameSessionStatus.Finalized)
                    {
                        yield return session;
                    }
                }
            }
        }
    }

    }

    public async Task<int?> GetBonusSessionIdAsync(int userId, DateOnly puzzleDate)
    {
        var key = GameSessionRedisKeys.BonusLookup(_settings.KeyPrefix, userId, puzzleDate);
        var value = await _database.StringGetAsync(key);
        return value.TryParse(out int id) && id > 0 ? id : null;
    }

    public async Task RememberBonusSessionAsync(GameSession session)
    {
        if (session.Type != GameSessionType.Bonus || session.UserId is not int userId)
            throw new ArgumentException("A registered bonus session is required.", nameof(session));

        var remaining = session.ExpiresAtUtc.GetValueOrDefault() - DateTime.UtcNow;
        if (remaining > TimeSpan.Zero)
        {
            var key = GameSessionRedisKeys.BonusLookup(_settings.KeyPrefix, userId, session.PuzzleDate);
            await _database.StringSetAsync(key, session.Id, remaining);
        }
    }

    public async Task<bool> CreateAsync(
        GameSession session)
    {
        ArgumentNullException.ThrowIfNull(session);

        if (session.Status != GameSessionStatus.Active)
        {
            throw new InvalidOperationException(
                "Only active game sessions can be created.");
        }

        RedisKey key = GameSessionRedisKeys.Session(
            _settings.KeyPrefix,
            session.Type,
            session.Id);

        TimeSpan ttl =
            GetActiveSessionTtl(session.Type);

        DateTime now = DateTime.UtcNow;

        GameSession created = Clone(session);

        created.Version = 0;
        created.UpdatedAtUtc = now;
        created.ExpiresAtUtc = now.Add(ttl);

        string json = JsonSerializer.Serialize(
            created,
            JsonOptions);

        bool success = await _database.StringSetAsync(
            key,
            json,
            expiry: ttl,
            when: When.NotExists);

        if (success)
        {
            CopyStoreMetadata(created, session);
        }

        return success;
    }

    public async Task<GameSessionUpdateResult> TryUpdateAsync(
        GameSession session,
        long expectedVersion)
    {
        GameSessionOperationResult result =
            await ExecuteUpdateAsync(
                session,
                expectedVersion,
                operation: null,
                responseJson: null);

        return result.Result;
    }

    public async Task<GameSessionOperationRecord?> GetOperationAsync(
        GameSessionType type,
        int sessionId,
        Guid operationId,
        int? userId,
        string? clientId)
    {
        if (operationId == Guid.Empty)
            throw new ArgumentException("OperationId cannot be empty.", nameof(operationId));

        if (userId is <= 0 || (userId is null && string.IsNullOrWhiteSpace(clientId)))
            throw new ArgumentException("A session owner is required.");

        var sessionKey = GameSessionRedisKeys.Session(_settings.KeyPrefix, type, sessionId);
        var operationsKey = GameSessionRedisKeys.Operations(_settings.KeyPrefix, type, sessionId);
        var result = await _database.ScriptEvaluateAsync(
            ReadOperationScript,
            [sessionKey, operationsKey, GameSessionRedisKeys.Unfinalized(_settings.KeyPrefix, type, sessionId)],
            [operationId.ToString("N"), userId?.ToString(System.Globalization.CultureInfo.InvariantCulture) ?? "", clientId ?? ""]);

        if (result.IsNull)
            return null;

        return JsonSerializer.Deserialize<GameSessionOperationRecord>((string)result!, JsonOptions)
            ?? throw new InvalidOperationException("Invalid game session operation data.");
    }

    public Task<GameSessionOperationResult> TryApplyOperationAsync(
        GameSession session,
        long expectedVersion,
        GameSessionOperation operation,
        string responseJson)
    {
        ArgumentNullException.ThrowIfNull(operation);

        if (string.IsNullOrWhiteSpace(responseJson))
        {
            throw new ArgumentException(
                "Response JSON cannot be empty.",
                nameof(responseJson));
        }

        return ExecuteUpdateAsync(
            session,
            expectedVersion,
            operation,
            responseJson);
    }

    private async Task<GameSessionOperationResult> ExecuteUpdateAsync(
        GameSession session,
        long expectedVersion,
        GameSessionOperation? operation,
        string? responseJson)
    {
        ArgumentNullException.ThrowIfNull(session);

        if (expectedVersion < 0 ||
            expectedVersion >= 9_007_199_254_740_991L)
        {
            throw new ArgumentOutOfRangeException(
                nameof(expectedVersion));
        }

        if (session.Version != expectedVersion)
        {
            return new GameSessionOperationResult(
                GameSessionUpdateResult.VersionConflict);
        }

        RedisKey sessionKey = GameSessionRedisKeys.Session(
            _settings.KeyPrefix,
            session.Type,
            session.Id);

        RedisKey operationsKey =
            GameSessionRedisKeys.Operations(
                _settings.KeyPrefix,
                session.Type,
                session.Id);

        GameSession updated = Clone(session);

        updated.Version = expectedVersion + 1;
        updated.UpdatedAtUtc = DateTime.UtcNow;

        if (updated.Status == GameSessionStatus.Solved ||
            updated.Status == GameSessionStatus.Expired ||
            updated.Status == GameSessionStatus.PendingFinalization)
        {
            updated.ExpiresAtUtc = null;
        }

        if (updated.Status == GameSessionStatus.Finalized)
        {
            updated.ExpiresAtUtc = updated.UpdatedAtUtc.AddHours(_settings.FinalizedSessionTtlHours);
        }

        string operationId = string.Empty;
        string fingerprint = string.Empty;
        string operationJson = string.Empty;

        if (operation is not null)
        {
            operationId =
                operation.OperationId.ToString("N");

            fingerprint =
                GameSessionOperationFingerprint.Create(
                    operation);

            var operationRecord =
                new GameSessionOperationRecord
                {
                    OperationId = operation.OperationId,
                    RequestFingerprint = fingerprint,
                    AppliedVersion = updated.Version,
                    ResponseJson = responseJson!,
                    ProcessedAtUtc = updated.UpdatedAtUtc
                };

            operationJson = JsonSerializer.Serialize(
                operationRecord,
                JsonOptions);
        }

        string sessionJson = JsonSerializer.Serialize(
            updated,
            JsonOptions);

        RedisResult rawResult =
            await _database.ScriptEvaluateAsync(
                UpdateScript,
                new RedisKey[]
                {
                    sessionKey,
                    operationsKey,
                    GameSessionRedisKeys.Unfinalized(_settings.KeyPrefix, session.Type, session.Id)
                },
                new RedisValue[]
                {
                    expectedVersion,
                    sessionJson,
                    operationId,
                    fingerprint,
                    operationJson,
                    _settings.MaxOperationsPerSession,
                    _settings.MaxOperationResponseBytes,
                    (long)TimeSpan.FromHours(_settings.FinalizedSessionTtlHours).TotalMilliseconds,
                    operation is null ? 0 : (int)operation.Type
                });

        RedisResult[] results =
            (RedisResult[]?)rawResult
            ?? throw new InvalidOperationException(
                "Invalid Redis update response.");

        if (results.Length != 2)
        {
            throw new InvalidOperationException(
                "Invalid Redis update response length.");
        }

        var result =
            (GameSessionUpdateResult)(int)results[0];

        if (!Enum.IsDefined(result))
        {
            throw new InvalidOperationException(
                "Unknown game session update result.");
        }

        string? recordJson = (string?)results[1];

        GameSessionOperationRecord? record = null;

        if (!string.IsNullOrWhiteSpace(recordJson))
        {
            record = JsonSerializer
                .Deserialize<GameSessionOperationRecord>(
                    recordJson,
                    JsonOptions)
                ?? throw new InvalidOperationException(
                    "Invalid operation response data.");
        }

        if (result == GameSessionUpdateResult.Success)
        {
            CopyStoreMetadata(updated, session);
        }

        return new GameSessionOperationResult(
            result,
            record);
    }

    private static GameSession NormalizeLegacySession(
        GameSession session)
    {
        if (session.UsedHint && session.HintCount == 0)
        {
            session.HintCount = 1;

            if (session.Status == GameSessionStatus.Active)
            {
                session.LastHintMoveIndex ??=
                    session.CurrentMoveIndex;
            }
        }

        return session;
    }

    private static GameSession Clone(
        GameSession session)
    {
        return JsonSerializer.Deserialize<GameSession>(
            JsonSerializer.Serialize(
                session,
                JsonOptions),
            JsonOptions)
            ?? throw new InvalidOperationException(
                "Invalid game session data.");
    }

    private static void CopyStoreMetadata(
        GameSession source,
        GameSession target)
    {
        target.Version = source.Version;
        target.UpdatedAtUtc = source.UpdatedAtUtc;
        target.ExpiresAtUtc = source.ExpiresAtUtc;
    }

    private TimeSpan GetActiveSessionTtl(
        GameSessionType type)
    {
        return type switch
        {
            GameSessionType.Daily =>
                TimeSpan.FromHours(
                    _settings.DailySessionTtlHours),

            GameSessionType.Bonus =>
                TimeSpan.FromHours(
                    _settings.BonusSessionTtlHours),

            _ => throw new ArgumentOutOfRangeException(
                nameof(type))
        };
    }
}
