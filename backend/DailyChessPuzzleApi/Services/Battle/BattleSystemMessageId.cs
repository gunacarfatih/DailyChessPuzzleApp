using System.Security.Cryptography;
using System.Text;

namespace DailyChessPuzzleApi.Services.Battle;

public static class BattleSystemMessageId
{
    public static Guid Create(
        Guid conversationId,
        Guid eventId,
        string eventType)
    {
        var value =
            $"battle:{conversationId:N}:{eventId:N}:{eventType}";

        var hash = SHA256.HashData(
            Encoding.UTF8.GetBytes(value));

        return new Guid(hash.AsSpan(0, 16));
    }
}