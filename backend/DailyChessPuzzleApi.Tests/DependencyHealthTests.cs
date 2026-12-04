using DailyChessPuzzleApi.HealthChecks;
using Microsoft.Extensions.Diagnostics.HealthChecks;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class DependencyHealthTests
{
    [PostgresFact]
    public async Task PostgreSQL_readiness_uses_the_disposable_database()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        await using var context = database.CreateContext();
        var result = await new PostgreSqlHealthCheck(context).CheckHealthAsync(new HealthCheckContext());
        Assert.Equal(HealthStatus.Healthy, result.Status);
    }

    [RedisFact]
    public async Task Redis_readiness_reports_latency_from_the_test_connection()
    {
        await using var redis = await RedisTestDatabase.CreateAsync();
        var result = await new RedisHealthCheck(redis.Connection).CheckHealthAsync(new HealthCheckContext());
        Assert.Equal(HealthStatus.Healthy, result.Status);
        Assert.True(Assert.IsType<double>(result.Data["latencyMs"]) >= 0);
    }
}
