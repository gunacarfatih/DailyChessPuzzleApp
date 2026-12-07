using System.Security.Cryptography;
using System.Text;
using DailyChessPuzzleApi.Services.Security;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class OtpHashServiceTests
{
    private const int UserId = 42;
    private const string Email = "user@example.test";
    private const string Code = "123456";

    private static OtpHashService CreateService(char key = 'o') =>
        CreateWithSecret(
            Convert.ToBase64String(
                Encoding.UTF8.GetBytes(new string(key, 32))));

    private static OtpHashService CreateWithSecret(string secret) =>
        new(Options.Create(new OtpSettings
        {
            Secret = secret
        }));

    [Fact]
    public void Same_inputs_produce_same_hash()
    {
        var first = CreateService();
        var second = CreateService();

        Assert.Equal(
            first.Hash(OtpPurpose.EmailVerification, UserId, Email, Code),
            second.Hash(OtpPurpose.EmailVerification, UserId, Email, Code));
    }

    [Fact]
    public void Different_codes_produce_different_hashes()
    {
        var service = CreateService();

        Assert.NotEqual(
            service.Hash(OtpPurpose.EmailVerification, UserId, Email, Code),
            service.Hash(OtpPurpose.EmailVerification, UserId, Email, "654321"));
    }

    [Theory]
    [InlineData(OtpPurpose.EmailVerification, OtpPurpose.PasswordReset)]
    [InlineData(OtpPurpose.EmailVerification, OtpPurpose.AccountDeletion)]
    [InlineData(OtpPurpose.PasswordReset, OtpPurpose.AccountDeletion)]
    public void Different_purposes_produce_different_hashes(
        OtpPurpose first,
        OtpPurpose second)
    {
        var service = CreateService();

        var hash = service.Hash(first, UserId, Email, Code);

        Assert.NotEqual(
            hash,
            service.Hash(second, UserId, Email, Code));

        Assert.False(
            service.Verify(second, UserId, Email, Code, hash));
    }

    [Fact]
    public void Different_users_produce_different_hashes()
    {
        var service = CreateService();

        var hash = service.Hash(
            OtpPurpose.AccountDeletion, UserId, Email, Code);

        Assert.NotEqual(
            hash,
            service.Hash(
                OtpPurpose.AccountDeletion, UserId + 1, Email, Code));

        Assert.False(
            service.Verify(
                OtpPurpose.AccountDeletion, UserId + 1, Email, Code, hash));
    }

    [Fact]
    public void Different_emails_produce_different_hashes()
    {
        var service = CreateService();

        Assert.NotEqual(
            service.Hash(OtpPurpose.EmailVerification, UserId, Email, Code),
            service.Hash(OtpPurpose.EmailVerification, UserId, "other@example.test", Code));
    }

    [Fact]
    public void Email_is_normalized()
    {
        var service = CreateService();

        Assert.Equal(
            service.Hash(OtpPurpose.EmailVerification, UserId, Email, Code),
            service.Hash(OtpPurpose.EmailVerification, UserId, " USER@EXAMPLE.TEST ", Code));
    }

    [Fact]
    public void Different_secrets_produce_different_hashes()
    {
        var first = CreateService('a');
        var second = CreateService('b');

        var hash = first.Hash(
            OtpPurpose.PasswordReset, UserId, Email, Code);

        Assert.NotEqual(
            hash,
            second.Hash(OtpPurpose.PasswordReset, UserId, Email, Code));

        Assert.False(
            second.Verify(OtpPurpose.PasswordReset, UserId, Email, Code, hash));
    }

    [Theory]
    [InlineData(OtpPurpose.EmailVerification)]
    [InlineData(OtpPurpose.PasswordReset)]
    [InlineData(OtpPurpose.AccountDeletion)]
    public void Correct_code_is_accepted(OtpPurpose purpose)
    {
        var service = CreateService();

        var hash = service.Hash(purpose, UserId, Email, Code);

        Assert.True(
            service.Verify(purpose, UserId, Email, Code, hash));
    }

    [Theory]
    [InlineData(OtpPurpose.EmailVerification)]
    [InlineData(OtpPurpose.PasswordReset)]
    [InlineData(OtpPurpose.AccountDeletion)]
    public void Wrong_code_is_rejected(OtpPurpose purpose)
    {
        var service = CreateService();

        var hash = service.Hash(purpose, UserId, Email, Code);

        Assert.False(
            service.Verify(purpose, UserId, Email, "654321", hash));
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData(" ")]
    [InlineData("ABC")]
    public void Empty_or_short_hash_is_rejected(string? hash)
    {
        Assert.False(
            CreateService().Verify(
                OtpPurpose.EmailVerification,
                UserId, Email, Code, hash));
    }

    [Fact]
    public void Invalid_hex_hash_is_rejected()
    {
        Assert.False(
            CreateService().Verify(
                OtpPurpose.EmailVerification,
                UserId, Email, Code, new string('Z', 64)));
    }

    [Fact]
    public void Invalid_base64_secret_is_rejected()
    {
        Assert.Throws<FormatException>(
            () => CreateWithSecret("invalid-base64!"));
    }

    [Theory]
    [InlineData(0)]
    [InlineData(16)]
    [InlineData(31)]
    [InlineData(33)]
    [InlineData(64)]
    public void Invalid_secret_length_is_rejected(int length)
    {
        var secret = Convert.ToBase64String(new byte[length]);

        Assert.Throws<InvalidOperationException>(
            () => CreateWithSecret(secret));
    }

    [Fact]
    public void Invalid_purpose_is_rejected()
    {
        Assert.Throws<ArgumentOutOfRangeException>(
            () => CreateService().Hash(
                (OtpPurpose)999, UserId, Email, Code));
    }

    [Theory]
    [InlineData(OtpPurpose.EmailVerification)]
    [InlineData(OtpPurpose.PasswordReset)]
    [InlineData(OtpPurpose.AccountDeletion)]
    public void Legacy_jwt_based_hash_is_rejected(OtpPurpose purpose)
    {
        var jwtKey = Encoding.UTF8.GetBytes(new string('s', 64));

        var legacyInput = purpose == OtpPurpose.AccountDeletion
            ? $"account-deletion:{UserId}:{Email}:{Code}"
            : $"{Email}:{Code}";

        var legacyHash = Convert.ToHexString(
            HMACSHA256.HashData(
                jwtKey,
                Encoding.UTF8.GetBytes(legacyInput)));

        Assert.False(
            CreateService().Verify(
                purpose, UserId, Email, Code, legacyHash));
    }

    [Fact]
    public void Hash_has_expected_sha256_hex_format()
    {
        var hash = CreateService().Hash(
            OtpPurpose.EmailVerification, UserId, Email, Code);

        Assert.Equal(64, hash.Length);
        Assert.Matches("^[0-9A-F]{64}$", hash);
    }

    [Fact]
    public void Hash_matches_expected_hmac_algorithm()
    {
        var key = Encoding.UTF8.GetBytes(new string('o', 32));

        var input = Encoding.UTF8.GetBytes(
            $"v1:email-verification:{UserId}:{Email}:{Code}");

        var expected = Convert.ToHexString(
            HMACSHA256.HashData(key, input));

        var actual = CreateService().Hash(
            OtpPurpose.EmailVerification, UserId, Email, Code);

        Assert.Equal(expected, actual);
    }
}
