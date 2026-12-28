
using System.Runtime.CompilerServices;
using System.Text.Json;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Games;

public sealed partial class RedisGameSessionStore
{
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

}
