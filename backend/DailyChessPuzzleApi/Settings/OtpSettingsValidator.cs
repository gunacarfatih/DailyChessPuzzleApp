using System.Security.Cryptography;
using System.Text;

namespace DailyChessPuzzleApi.Settings;

public static class OtpSettingsValidator
{
    public static void Validate(
        OtpSettings? settings,
        string jwtSecret)
    {
        if (settings == null ||
            string.IsNullOrWhiteSpace(settings.Secret))
        {
            throw new InvalidOperationException(
                "OTP secret is required.");
        }

        byte[] key;

        try
        {
            key = Convert.FromBase64String(settings.Secret);
        }
        catch (FormatException)
        {
            throw new InvalidOperationException(
                "OTP secret must be valid Base64.");
        }

        try
        {
            if (key.Length != 32)
            {
                throw new InvalidOperationException(
                    "OTP secret must contain exactly 32 bytes.");
            }

            if (string.Equals(
                    settings.Secret,
                    jwtSecret,
                    StringComparison.Ordinal) ||
                CryptographicOperations.FixedTimeEquals(
                    key,
                    Encoding.UTF8.GetBytes(jwtSecret)))
            {
                throw new InvalidOperationException(
                    "OTP secret must be different from JWT secret.");
            }
        }
        finally
        {
            CryptographicOperations.ZeroMemory(key);
        }
    }
}
