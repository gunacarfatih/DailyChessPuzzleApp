using DailyChessPuzzleApi.Helpers;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class CountryCodeHelperTests
{
    [Theory]
    [InlineData(" tr ", "TR")]
    [InlineData("İT", null)]
    [InlineData("zz", null)]
    [InlineData("GBR", null)]
    [InlineData(null, null)]
    public void Only_supported_two_letter_ASCII_codes_normalize(string? input, string? expected)
    {
        Assert.Equal(expected, CountryCodeHelper.Normalize(input));
        Assert.Equal(expected != null, CountryCodeHelper.IsValid(input));
    }
}
