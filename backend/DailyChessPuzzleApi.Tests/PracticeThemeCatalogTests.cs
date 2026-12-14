using DailyChessPuzzleApi.Services.Practice;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class PracticeThemeCatalogTests
{
    [Theory]
    [InlineData("fork", "fork")]
    [InlineData("FORK", "fork")]
    [InlineData("PIN", "pin")]
    [InlineData("matein1", "mateIn1")]
    [InlineData("MATEIN5", "mateIn5")]
    [InlineData("discoveredattack", "discoveredAttack")]
    public void Known_theme_is_normalized(
        string input,
        string expected)
    {
        Assert.True(
            PracticeThemeCatalog.TryNormalize(
                input, out var actual));

        Assert.Equal(expected, actual);
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("unknownTheme")]
    [InlineData("doubleAttack")]
    public void Unknown_theme_is_rejected(string? input)
    {
        Assert.False(
            PracticeThemeCatalog.TryNormalize(
                input, out _));
    }

    [Fact]
    public void Duplicate_themes_are_removed()
    {
        var result = PracticeThemeCatalog.Normalize(
            ["fork", "FORK", "pin"]);

        Assert.Equal(
            new[] { "fork", "pin" },
            result.ToArray());
    }

    [Fact]
    public void Theme_order_is_deterministic()
    {
        var first = PracticeThemeCatalog.Normalize(
            ["pin", "fork", "mateIn1"]);

        var second = PracticeThemeCatalog.Normalize(
            ["mateIn1", "fork", "pin"]);

        Assert.Equal(first.ToArray(), second.ToArray());
    }

    [Fact]
    public void Empty_selection_is_allowed()
    {
        Assert.Empty(
            PracticeThemeCatalog.Normalize([]));
    }

    [Fact]
    public void Invalid_theme_selection_is_rejected()
    {
        Assert.Throws<ArgumentException>(() =>
            PracticeThemeCatalog.Normalize(
                ["fork", "invalidTheme"]));
    }

    [Fact]
    public void Maximum_theme_count_is_enforced()
    {
        Assert.Throws<ArgumentException>(() =>
            PracticeThemeCatalog.Normalize(
                ["fork", "pin", "skewer"], 2));
    }

    [Fact]
    public void Catalog_has_no_duplicate_themes()
    {
        var themes = PracticeThemeCatalog.GetAll()
            .ToArray();

        Assert.NotEmpty(themes);

        Assert.Equal(
            themes.Length,
            themes.Distinct(
                StringComparer.OrdinalIgnoreCase).Count());
    }
}