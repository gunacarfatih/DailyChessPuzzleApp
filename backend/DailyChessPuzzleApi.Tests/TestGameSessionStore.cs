using System.Text.Json;
using System.Text.Json.Serialization;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Npgsql;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Tests;

internal static class TestGameSessionStore
{
    private static readonly Lazy<IConnectionMultiplexer> Connection = new(() =>
        ConnectionMultiplexer.Connect(Environment.GetEnvironmentVariable("DCP_TEST_REDIS")
            ?? "127.0.0.1:1,abortConnect=false,connectTimeout=500,connectRetry=0"));

    public static IGameSessionStore Create(ApplicationDbContext context)
    {
        var schema = new NpgsqlConnectionStringBuilder(context.Database.GetConnectionString()).SearchPath;
        return Create(schema ?? throw new InvalidOperationException("A disposable test schema is required."));
    }

    public static IGameSessionStore Create(string schema) =>
        new RedisGameSessionStore(Connection.Value, Options.Create(new GameSessionSettings
        {
            KeyPrefix = Prefix(schema)
        }));

    public static Task<bool> DeleteSessionAsync(ApplicationDbContext context, GameSessionType type, int id)
    {
        var schema = new NpgsqlConnectionStringBuilder(context.Database.GetConnectionString()).SearchPath!;
        return Connection.Value.GetDatabase().KeyDeleteAsync(GameSessionRedisKeys.Session(Prefix(schema), type, id));
    }

    public static async Task SetBonusTimingAsync(ApplicationDbContext context, int sessionId, DateTime startedAt)
    {
        var schema = new NpgsqlConnectionStringBuilder(context.Database.GetConnectionString()).SearchPath!;
        var session = await Create(schema).GetAsync(GameSessionType.Bonus, sessionId)
            ?? throw new InvalidOperationException("The test must start the bonus first.");
        session.StartedAtUtc = startedAt;
        session.DeadlineUtc = startedAt.AddMinutes(5);
        session.CompletedAtUtc = session.IsSolved ? startedAt.AddSeconds(60) : null;
        session.TotalElapsedMilliseconds = session.IsSolved ? 60_000 : null;
        session.CompensatedOpponentMoves = 0;
        session.ServerCompensationMilliseconds = 0;
        session.AnimationCompensationMilliseconds = null;
        session.AdjustedElapsedMilliseconds = null;
        session.NextMoveAllowedAtUtc = null;

        var json = JsonSerializer.Serialize(session, new JsonSerializerOptions(JsonSerializerDefaults.Web)
        {
            IgnoreReadOnlyProperties = true
        });
        var redis = Connection.Value.GetDatabase();
        var key = GameSessionRedisKeys.Session(Prefix(schema), session.Type, session.Id);
        await redis.StringSetAsync(key, json, Expiration.KeepTtl);
        if (session.IsSolved)
            await redis.StringSetAsync(GameSessionRedisKeys.Unfinalized(Prefix(schema), session.Type, session.Id), json);
    }


    public static async Task SetDailyTimingAsync(
        ApplicationDbContext context,
        int sessionId,
        DateTime startedAt)
    {
        var schema = new NpgsqlConnectionStringBuilder(
            context.Database.GetConnectionString()).SearchPath!;

        var session = await Create(schema)
            .GetAsync(GameSessionType.Daily, sessionId)
            ?? throw new InvalidOperationException(
                "The test must start the daily session first.");

        if (session.Status != GameSessionStatus.Active)
            throw new InvalidOperationException(
                "The session must be active.");

        session.StartedAtUtc = startedAt;
        session.CompensatedOpponentMoves = 0;
        session.ServerCompensationMilliseconds = 0;
        session.AnimationCompensationMilliseconds = null;
        session.AdjustedElapsedMilliseconds = null;
        session.NextMoveAllowedAtUtc = null;

        var json = JsonSerializer.Serialize(
            session,
            new JsonSerializerOptions(JsonSerializerDefaults.Web)
            {
                IgnoreReadOnlyProperties = true
            });

        var redis = Connection.Value.GetDatabase();

        var key = GameSessionRedisKeys.Session(
            Prefix(schema), session.Type, session.Id);

        await redis.StringSetAsync(
            key, json, Expiration.KeepTtl);
    }

    private static string Prefix(string schema) => $"dcp_test:game:{schema}";
}
