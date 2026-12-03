
using DailyChessPuzzleApi.Services;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Tests;

internal sealed class RedisTestDatabase : IAsyncDisposable
{
    private const int DeleteBatchSize = 256;

    private readonly ConnectionMultiplexer _connection;

    private int _disposed;

    private RedisTestDatabase(
        ConnectionMultiplexer connection,
        string keyPrefix)
    {
        _connection = connection;
        KeyPrefix = keyPrefix;
    }

    public string KeyPrefix { get; }

    public IDatabase Database =>
        _connection.GetDatabase();

    public IConnectionMultiplexer Connection =>
        _connection;

    public static string ConnectionString =>
        Environment.GetEnvironmentVariable("DCP_TEST_REDIS")
        ?? throw new InvalidOperationException(
            "DCP_TEST_REDIS is not configured.");

    public static async Task<RedisTestDatabase> CreateAsync()
    {
        var connection =
            await ConnectionMultiplexer.ConnectAsync(
                ConnectionString);

        try
        {
            await connection.GetDatabase().PingAsync();

            return new RedisTestDatabase(
                connection,
                $"dcp_test:{Guid.NewGuid():N}:");
        }
        catch
        {
            await connection.DisposeAsync();
            throw;
        }
    }

    public string CreateKey(string suffix)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(suffix);

        return $"{KeyPrefix}{suffix}";
    }

    public LeaderboardCacheService CreateCacheService()
    {
        return new LeaderboardCacheService(_connection);
    }

    public async ValueTask DisposeAsync()
    {
        if (Interlocked.Exchange(ref _disposed, 1) != 0)
        {
            return;
        }

        try
        {
            var database = Database;

            foreach (var endpoint in _connection.GetEndPoints())
            {
                var server = _connection.GetServer(endpoint);

                if (!server.IsConnected || server.IsReplica)
                {
                    continue;
                }

                var batch = new List<RedisKey>(DeleteBatchSize);

                await foreach (var key in server.KeysAsync(
                    database: database.Database,
                    pattern: $"{KeyPrefix}*"))
                {
                    batch.Add(key);

                    if (batch.Count >= DeleteBatchSize)
                    {
                        await DeleteBatchAsync(database, batch);

                        batch.Clear();
                    }
                }

                if (batch.Count > 0)
                {
                    await DeleteBatchAsync(database, batch);
                }
            }
        }
        finally
        {
            await _connection.DisposeAsync();
        }
    }

    private static async Task DeleteBatchAsync(
        IDatabase database,
        List<RedisKey> keys)
    {
        var tasks = new Task<bool>[keys.Count];

        for (var i = 0; i < keys.Count; i++)
        {
            tasks[i] = database.KeyDeleteAsync(keys[i]);
        }

        await Task.WhenAll(tasks);
    }
}
