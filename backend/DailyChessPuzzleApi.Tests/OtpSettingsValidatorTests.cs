using System.Text;
using DailyChessPuzzleApi.Settings;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class OtpSettingsValidatorTests
{
    private static readonly string JwtSecret =
        new string('s', 64);

    private static string CreateSecret(int length) =>
        Convert.ToBase64String(
            Encoding.UTF8.GetBytes(new string('o', length)));

    [Fact]
    public void Missing_settings_are_rejected()
    {
        var error = Assert.Throws<InvalidOperationException>(
            () => OtpSettingsValidator.Validate(null, JwtSecret));

        Assert.Equal("OTP secret is required.", error.Message);
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData(" ")]
    public void Missing_secret_is_rejected(string? secret)
    {
        var error = Assert.Throws<InvalidOperationException>(
            () => OtpSettingsValidator.Validate(
                new OtpSettings { Secret = secret! },
                JwtSecret));

        Assert.Equal("OTP secret is required.", error.Message);
    }

    [Fact]
    public void Invalid_base64_is_rejected()
    {
        var error = Assert.Throws<InvalidOperationException>(
            () => OtpSettingsValidator.Validate(
                new OtpSettings { Secret = "invalid!" },
                JwtSecret));

        Assert.Equal(
            "OTP secret must be valid Base64.",
            error.Message);
    }

    [Theory]
    [InlineData(16)]
    [InlineData(31)]
    [InlineData(33)]
    [InlineData(64)]
    public void Invalid_key_length_is_rejected(int length)
    {
        var error = Assert.Throws<InvalidOperationException>(
            () => OtpSettingsValidator.Validate(
                new OtpSettings
                {
                    Secret = CreateSecret(length)
                },
                JwtSecret));

        Assert.Equal(
            "OTP secret must contain exactly 32 bytes.",
            error.Message);
    }

    [Fact]
    public void Identical_secret_strings_are_rejected()
    {
        var secret = CreateSecret(32);

        var error = Assert.Throws<InvalidOperationException>(
            () => OtpSettingsValidator.Validate(
                new OtpSettings { Secret = secret },
                secret));

        Assert.Equal(
            "OTP secret must be different from JWT secret.",
            error.Message);
    }

    [Fact]
    public void Identical_key_bytes_are_rejected()
    {
        var secret = CreateSecret(32);

        var error = Assert.Throws<InvalidOperationException>(
            () => OtpSettingsValidator.Validate(
                new OtpSettings { Secret = secret },
                new string('o', 32)));

        Assert.Equal(
            "OTP secret must be different from JWT secret.",
            error.Message);
    }

    [Fact]
    public void Valid_independent_secret_is_accepted()
    {
        OtpSettingsValidator.Validate(
            new OtpSettings
            {
                Secret = CreateSecret(32)
            },
            JwtSecret);
    }
}
