using System.Globalization;
using System.Security.Cryptography;
using System.Text;
using DailyChessPuzzleApi.DTOs.Practice;

namespace DailyChessPuzzleApi.Services.Practice;

public static class PracticeOperationFingerprint
{
    public static string Create(PracticeActionRequest request)
    {
        var value = string.Join(
            "|",
            ((int)request.Action).ToString(
                CultureInfo.InvariantCulture),
            request.PuzzleId.ToString(
                CultureInfo.InvariantCulture),
            request.Version.ToString(
                CultureInfo.InvariantCulture),
            request.Move?.Trim().ToLowerInvariant() ?? "");

        return Convert.ToHexString(
            SHA256.HashData(
                Encoding.UTF8.GetBytes(value)));
    }
}