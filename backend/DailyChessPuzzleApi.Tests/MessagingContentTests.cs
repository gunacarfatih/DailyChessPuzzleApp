using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Services.Messaging;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class MessagingContentTests
{
    private readonly MessageContentValidator _validator =
        new(Options.Create(new MessagingSettings
        {
            MaximumMessageLength = 1000
        }));

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData(" ")]
    [InlineData("\r\n\t")]
    public void Empty_messages_are_rejected(string? content)
    {
        Assert.Throws<AppException>(
            () => _validator.Validate(content));
    }

    [Theory]
    [InlineData("Hello", "Hello")]
    [InlineData("  Hello  ", "Hello")]
    [InlineData("Hello\nWorld", "Hello\nWorld")]
    [InlineData("Hello\tWorld", "Hello\tWorld")]
    [InlineData("Chess ♟️", "Chess ♟️")]
    [InlineData("Merhaba 😊", "Merhaba 😊")]
    public void Valid_content_is_preserved(
        string input,
        string expected)
    {
        Assert.Equal(
            expected,
            _validator.Validate(input));
    }

    [Theory]
    [InlineData("Hello\0World")]
    [InlineData("Hello\u0001World")]
    [InlineData("Hello\u007FWorld")]
    public void Invalid_control_characters_are_rejected(
        string input)
    {
        Assert.Throws<AppException>(
            () => _validator.Validate(input));
    }

    [Fact]
    public void Maximum_length_is_accepted()
    {
        var content = new string('a', 1000);

        Assert.Equal(
            content,
            _validator.Validate(content));
    }

    [Fact]
    public void Oversized_message_is_rejected()
    {
        Assert.Throws<AppException>(
            () => _validator.Validate(
                new string('a', 1001)));
    }

    [Fact]
    public void Fingerprint_is_deterministic()
    {
        Assert.Equal(
            MessageFingerprint.Create("Hello"),
            MessageFingerprint.Create("Hello"));
    }

    [Fact]
    public void Different_content_has_different_fingerprint()
    {
        Assert.NotEqual(
            MessageFingerprint.Create("Hello"),
            MessageFingerprint.Create("hello"));
    }

    [Fact]
    public void Fingerprint_has_expected_length()
    {
        var fingerprint =
            MessageFingerprint.Create("Checkrix");

        Assert.Equal(64, fingerprint.Length);
        Assert.Matches("^[A-F0-9]{64}$", fingerprint);
    }
}