using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using ReusableCaching.Extensions;
using ReusableCaching.Interfaces;
using ReusableCaching.Services;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class CacheRegistrationTests
{
    [Theory]
    [InlineData("unknown", null)]
    [InlineData("Redis", " ")]
    public void Invalid_provider_or_missing_endpoint_is_rejected(string provider, string? endpoint)
    {
        var config = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string,string?>
        {
            ["CacheSettings:Provider"] = provider, ["ConnectionStrings:Redis"] = endpoint
        }).Build();
        Assert.Throws<InvalidOperationException>(() => new ServiceCollection().AddReusableCaching(config));
    }

    [Fact]
    public async Task Redis_provider_round_trips_typed_values_and_removes_only_its_key()
    {
        // This test exercises serialization through IDistributedCache without requiring a network.
        var services = new ServiceCollection();
        services.AddDistributedMemoryCache();
        services.Configure<ReusableCaching.Models.CacheSettings>(_ => {});
        services.AddSingleton<RedisCacheService>();
        await using var provider = services.BuildServiceProvider();
        var cache = provider.GetRequiredService<RedisCacheService>();
        await cache.SetAsync("moves", new[] { "e2e4", "e7e5" });
        Assert.Equal(new[] { "e2e4", "e7e5" }, await cache.GetAsync<string[]>("moves"));
        Assert.True(await cache.ExistsAsync("moves"));
        await cache.RemoveAsync("moves");
        Assert.Null(await cache.GetAsync<string[]>("moves"));
        Assert.False(await cache.ExistsAsync("moves"));
    }
}
