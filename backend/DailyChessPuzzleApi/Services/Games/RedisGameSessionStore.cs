
using System.Runtime.CompilerServices;
using System.Text.Json;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Games;

public sealed partial class RedisGameSessionStore : IGameSessionStore
{
    private readonly IConnectionMultiplexer _redis;
    private readonly IDatabase _database;
    private readonly GameSessionSettings _settings;

    private static readonly JsonSerializerOptions JsonOptions =
        new(JsonSerializerDefaults.Web)
        {
            IgnoreReadOnlyProperties = true
        };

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
