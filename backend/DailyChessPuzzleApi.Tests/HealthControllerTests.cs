using System.Text.Json;
using DailyChessPuzzleApi.Controllers;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Diagnostics.HealthChecks;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class HealthControllerTests
{
    [Fact]
    public async Task Readiness_filters_checks_and_public_failure_hides_diagnostics()
    {
        var services = new ServiceCollection();
        services.AddLogging();
        services.AddHealthChecks()
            .AddCheck("storage", () => HealthCheckResult.Healthy(), tags: ["ready"])
            .AddCheck("private-probe", () => HealthCheckResult.Unhealthy("internal path"));
        await using var provider = services.BuildServiceProvider();
        var controller = new HealthController(provider.GetRequiredService<HealthCheckService>());
        var ready = Assert.IsType<OkObjectResult>(await controller.GetReadiness(default));
        var readyBody = JsonSerializer.SerializeToElement(ready.Value);
        Assert.Equal("storage", Assert.Single(readyBody.GetProperty("checks").EnumerateArray()).GetProperty("name").GetString());
        var health = Assert.IsType<ObjectResult>(await controller.GetHealth(default));
        Assert.Equal(503, health.StatusCode);
        var body = JsonSerializer.Serialize(health.Value);
        Assert.Contains("Unhealthy", body);
        Assert.DoesNotContain("internal path", body);
    }
}
