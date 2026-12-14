using System.Text.Json;
using DailyChessPuzzleApi.Models.Battle;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class RedisBattleSessionStore
{
    public async Task<BattleStoreResult> TryUpdateAsync(
        BattleSession session,
        long expectedVersion,
        BattleOperationRecord? operation = null,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(session);

        cancellationToken.ThrowIfCancellationRequested();

        if (expectedVersion < 0 ||
            session.Version != expectedVersion + 1)
        {
            return new BattleStoreResult(
                BattleUpdateResult.VersionConflict);
        }

        if (operation is not null &&
            (operation.OperationId == Guid.Empty ||
             operation.AppliedVersion != session.Version ||
             string.IsNullOrWhiteSpace(operation.Fingerprint)))
        {
            throw new ArgumentException(
                "Invalid Battle operation.");
        }

        var deadlineMs = session.DeadlineUtc.HasValue
            ? new DateTimeOffset(
                session.DeadlineUtc.Value)
                .ToUnixTimeMilliseconds()
            : 0L;

        var operationJson = operation is null
            ? string.Empty
            : JsonSerializer.Serialize(operation, Json);

        var result = await _database.ScriptEvaluateAsync(
            BattleRedisScripts.Update,
            [
                BattleRedisKeys.Session(_prefix, session.Id),
                BattleRedisKeys.Operations(_prefix, session.Id),
                BattleRedisKeys.Player(
                    _prefix, session.PlayerA.UserId),
                BattleRedisKeys.Player(
                    _prefix, session.PlayerB.UserId),
                BattleRedisKeys.Recoverable(_prefix)
            ],
            [
                JsonSerializer.Serialize(session, Json),
                expectedVersion,
                operation?.OperationId.ToString("N") ?? "",
                operation?.Fingerprint ?? "",
                operationJson,
                settings.Value.MaxOperationsPerSession,
                settings.Value.MaxOperationResponseBytes,
                (long)TimeSpan.FromHours(
                    settings.Value.FinalizedSessionTtlHours)
                    .TotalSeconds,
                session.Id.ToString("N"),
                operation?.UserId ?? 0,
                deadlineMs
            ]);

        var values = (RedisResult[])result!;

        var status = (BattleUpdateResult)(int)values[0];

        BattleOperationRecord? previous = null;

        if (status == BattleUpdateResult.AlreadyProcessed)
        {
            previous =
                JsonSerializer.Deserialize<BattleOperationRecord>(
                    values[1].ToString(), Json);
        }

        return new BattleStoreResult(status, previous);
    }

    public async Task<IReadOnlyList<Guid>> GetRecoverableAsync(
        CancellationToken cancellationToken = default)
    {
        var result = new List<Guid>();

        await foreach (var value in _database.SetScanAsync(
            BattleRedisKeys.Recoverable(_prefix),
            pageSize: 256)
            .WithCancellation(cancellationToken))
        {
            if (Guid.TryParse(value.ToString(), out var id))
                result.Add(id);
        }

        return result.Distinct().ToArray();
    }
}