using System.Text.Json;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class RedisBattleSessionStore(
    IConnectionMultiplexer redis,
    IOptions<GameSessionSettings> settings)
    : IBattleSessionStore
{
    private readonly IDatabase _database =
        redis.GetDatabase();

    private readonly string _prefix =
        settings.Value.KeyPrefix;

    private static readonly JsonSerializerOptions Json =
        new(JsonSerializerDefaults.Web)
        {
            IgnoreReadOnlyProperties = true
        };

    public async Task<BattleUpdateResult> CreateAsync(
        BattleSession session,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(session);

        if (session.Id == Guid.Empty ||
            session.PlayerA.UserId <= 0 ||
            session.PlayerB.UserId <= 0 ||
            session.PlayerA.UserId == session.PlayerB.UserId ||
            session.Version != 0 ||
            session.IsFinalized)
        {
            throw new ArgumentException(
                "Invalid Battle session.");
        }

        cancellationToken.ThrowIfCancellationRequested();

        var result = await _database.ScriptEvaluateAsync(
            BattleRedisScripts.Create,
            [
                BattleRedisKeys.Session(_prefix, session.Id),
                BattleRedisKeys.Player(
                    _prefix, session.PlayerA.UserId),
                BattleRedisKeys.Player(
                    _prefix, session.PlayerB.UserId),
                BattleRedisKeys.Recoverable(_prefix)
            ],
            [
                JsonSerializer.Serialize(session, Json),
                session.Id.ToString("N")
            ]);

        return (BattleUpdateResult)(int)result;
    }

    public async Task<BattleSession?> GetAsync(
        Guid matchId,
        CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();

        var value = await _database.StringGetAsync(
            BattleRedisKeys.Session(_prefix, matchId));

        return value.IsNull
            ? null
            : JsonSerializer.Deserialize<BattleSession>(
                value.ToString(), Json);
    }

    public async Task<BattleSession?> GetActiveAsync(
        int userId,
        CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();

        var playerKey = BattleRedisKeys.Player(
            _prefix, userId);

        var value = await _database.StringGetAsync(
            playerKey);

        if (value.IsNull)
            return null;

        if (!Guid.TryParse(value.ToString(), out var matchId))
        {
            const string cleanupInvalidPointer = """
                if redis.call('GET', KEYS[1]) == ARGV[1] then
                    return redis.call('DEL', KEYS[1])
                end

                return 0
                """;

            await _database.ScriptEvaluateAsync(
                cleanupInvalidPointer,
                [playerKey],
                [value]);

            return null;
        }

        var session = await GetAsync(
            matchId, cancellationToken);

        if (session is null || session.IsFinalized)
        {
            const string cleanupStalePointer = """
                if redis.call('GET', KEYS[1]) ~= ARGV[1] then
                    return 0
                end

                local raw = redis.call('GET', KEYS[2])

                if raw then
                    local current = cjson.decode(raw)

                    if not current.isFinalized then
                        return 0
                    end
                end

                return redis.call('DEL', KEYS[1])
                """;

            await _database.ScriptEvaluateAsync(
                cleanupStalePointer,
                [
                    playerKey,
                    BattleRedisKeys.Session(_prefix, matchId)
                ],
                [value]);

            return null;
        }

        if (session.PlayerA.UserId != userId &&
            session.PlayerB.UserId != userId)
        {
            return null;
        }

        return session;
    }

    public async Task<BattleOperationRecord?> GetOperationAsync(
        Guid matchId,
        Guid operationId,
        CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();

        var value = await _database.HashGetAsync(
            BattleRedisKeys.Operations(_prefix, matchId),
            operationId.ToString("N"));

        return value.IsNull
            ? null
            : JsonSerializer.Deserialize<BattleOperationRecord>(
                value.ToString(), Json);
    }
}