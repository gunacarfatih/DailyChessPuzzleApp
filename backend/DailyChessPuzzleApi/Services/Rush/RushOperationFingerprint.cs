using System.Globalization;
using System.Security.Cryptography;
using System.Text;
using DailyChessPuzzleApi.DTOs.Rush;

namespace DailyChessPuzzleApi.Services.Rush;

public static class RushOperationFingerprint
{
    public static string Create(RushMoveRequest request)
    {
        string value = string.Join(
            "|",
            "move",
            request.PuzzleId.ToString(CultureInfo.InvariantCulture),
            request.Version.ToString(CultureInfo.InvariantCulture),
            request.Move.Trim().ToLowerInvariant());

        return Convert.ToHexString(
            SHA256.HashData(Encoding.UTF8.GetBytes(value)));
    }
}