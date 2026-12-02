using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class PuzzleCacheSettingsTests
{
    [Fact]
    public void DefaultSettings_HaveExpectedValues()
    {
        var settings = new PuzzleCacheSettings();

        Assert.Equal(10_000, settings.MaxEntries);
        Assert.Equal(30, settings.SlidingExpirationMinutes);
        Assert.Equal(120, settings.AbsoluteExpirationMinutes);
    }

    [Fact]
    public void SectionName_HasExpectedValue()
    {
        Assert.Equal(
            "PuzzleCache",
            PuzzleCacheSettings.SectionName);
    }

    [Theory]
    [InlineData(10000, 30, 120)]
    [InlineData(1, 1, 1)]
    [InlineData(100, 10, 10)]
    [InlineData(50000, 60, 240)]
    [InlineData(500, 5, 60)]
    public void Constructor_ValidSettings_CreatesService(
        int maxEntries,
        int slidingMinutes,
        int absoluteMinutes)
    {
        using var provider =
            new ServiceCollection().BuildServiceProvider();

        var settings = CreateSettings(
            maxEntries,
            slidingMinutes,
            absoluteMinutes);

        using var service = new PuzzleCacheService(
            provider.GetRequiredService<IServiceScopeFactory>(),
            Options.Create(settings),
            NullLogger<PuzzleCacheService>.Instance);

        Assert.NotNull(service);
    }

    [Theory]
    [InlineData(0, 30, 120)]
    [InlineData(-1, 30, 120)]
    [InlineData(int.MinValue, 30, 120)]
    [InlineData(10000, 0, 120)]
    [InlineData(10000, -1, 120)]
    [InlineData(10000, int.MinValue, 120)]
    [InlineData(10000, 30, 0)]
    [InlineData(10000, 30, -1)]
    [InlineData(10000, 30, int.MinValue)]
    [InlineData(10000, 120, 30)]
    [InlineData(10000, 31, 30)]
    public void Constructor_InvalidSettings_ThrowsException(
        int maxEntries,
        int slidingMinutes,
        int absoluteMinutes)
    {
        using var provider =
            new ServiceCollection().BuildServiceProvider();

        var settings = CreateSettings(
            maxEntries,
            slidingMinutes,
            absoluteMinutes);

        var exception = Assert.Throws<InvalidOperationException>(
            () => new PuzzleCacheService(
                provider.GetRequiredService<IServiceScopeFactory>(),
                Options.Create(settings),
                NullLogger<PuzzleCacheService>.Instance));

        Assert.Equal(
            "Invalid puzzle cache settings.",
            exception.Message);
    }

    private static PuzzleCacheSettings CreateSettings(
        int maxEntries,
        int slidingMinutes,
        int absoluteMinutes)
    {
        return new PuzzleCacheSettings
        {
            MaxEntries = maxEntries,
            SlidingExpirationMinutes = slidingMinutes,
            AbsoluteExpirationMinutes = absoluteMinutes
        };
    }
}