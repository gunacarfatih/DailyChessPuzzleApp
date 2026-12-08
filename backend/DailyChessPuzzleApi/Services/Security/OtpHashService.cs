using System.Globalization;
using System.Security.Cryptography;
using System.Text;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Security;

public sealed class OtpHashService
{
    private readonly byte[] _key;

    public OtpHashService(IOptions<OtpSettings> options)
    {
        _key = Convert.FromBase64String(options.Value.Secret);

        if (_key.Length != 32)
        {
            throw new InvalidOperationException(
                "OTP secret must contain exactly 32 bytes.");
        }
    }

    public string Hash(
        OtpPurpose purpose,
        int userId,
        string email,
        string code)
    {
        var purposeName = purpose switch
        {
            OtpPurpose.EmailVerification => "email-verification",
            OtpPurpose.Registration => "registration",
            OtpPurpose.LegacyVerification => "legacy-verification",
            OtpPurpose.EmailChange => "email-change",
            OtpPurpose.PasswordReset => "password-reset",
            OtpPurpose.AccountDeletion => "account-deletion",
            _ => throw new ArgumentOutOfRangeException(nameof(purpose))
        };

        var normalizedEmail = email.Trim().ToLowerInvariant();

        var normalizedUserId =
            userId.ToString(CultureInfo.InvariantCulture);

        var value = Encoding.UTF8.GetBytes(
            $"v1:{purposeName}:{normalizedUserId}:{normalizedEmail}:{code}");

        return Convert.ToHexString(
            HMACSHA256.HashData(_key, value));
    }

    public bool Verify(
        OtpPurpose purpose,
        int userId,
        string email,
        string code,
        string? storedHash)
    {
        if (string.IsNullOrEmpty(storedHash) ||
            storedHash.Length != 64)
        {
            return false;
        }

        byte[] expected;

        try
        {
            expected = Convert.FromHexString(storedHash);
        }
        catch (FormatException)
        {
            return false;
        }

        var actual = Convert.FromHexString(
            Hash(purpose, userId, email, code));

        return CryptographicOperations.FixedTimeEquals(
            expected,
            actual);
    }
}
