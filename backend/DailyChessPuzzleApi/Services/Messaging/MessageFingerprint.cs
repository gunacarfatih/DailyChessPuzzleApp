using System.Security.Cryptography;
using System.Text;

namespace DailyChessPuzzleApi.Services.Messaging;

public static class MessageFingerprint
{
    public static string Create(string content)
    {
        return Convert.ToHexString(
            SHA256.HashData(
                Encoding.UTF8.GetBytes(content)));
    }
}