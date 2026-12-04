using DailyChessPuzzleApi.Services;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class PublicIdServiceTests
{
    private static PublicIdService Create(string secret) =>
        new(Options.Create(new PublicIdSettings { Secret = secret }));

    [Fact]
    public void Identifier_survives_restart_and_changes_with_owner_or_key()
    {
        const string key = "test-only-key-a";
        var id = Create(key).Generate(42);
        Assert.Matches("^[A-Za-z0-9_-]{43}$", id);
        Assert.Equal(id, Create(key).Generate(42));
        Assert.NotEqual(id, Create(key).Generate(43));
        Assert.NotEqual(id, Create("test-only-key-b").Generate(42));
    }

    [Fact]
    public void Missing_key_or_invalid_owner_cannot_generate_identifier()
    {
        Assert.Throws<InvalidOperationException>(() => Create(" "));
        Assert.Throws<ArgumentOutOfRangeException>(() => Create("fixture").Generate(0));
    }
}
