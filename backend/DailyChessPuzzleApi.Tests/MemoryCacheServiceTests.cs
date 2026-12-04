using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Options;
using ReusableCaching.Models;
using ReusableCaching.Services;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class MemoryCacheServiceTests
{
    [Fact]
    public async Task Replacement_and_removal_only_affect_the_requested_key()
    {
        using var cache = new MemoryCache(new MemoryCacheOptions());
        var service = new MemoryCacheService(cache, Options.Create(new CacheSettings()));
        Assert.Null(await service.GetAsync<string>("a"));
        await service.SetAsync("a", "old");
        await service.SetAsync("b", "other");
        await service.SetAsync("a", "new");
        Assert.Equal("new", await service.GetAsync<string>("a"));
        await service.RemoveAsync("a");
        Assert.False(await service.ExistsAsync("a"));
        Assert.Equal("other", await service.GetAsync<string>("b"));
    }
}
