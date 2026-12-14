using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using DailyChessPuzzleApi.DTOs.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public static class BattleOperationFingerprint
{
    public static string Create(
        int userId,
        BattleActionRequest request)
    {
        var payload = JsonSerializer.Serialize(new
        {
            UserId = userId,
            request.Version,
            request.PuzzleId,
            request.PuzzlePosition,
            request.CurrentMoveIndex,
            Action = (int)request.Action,
            Move = request.Move?
                .Trim()
                .ToLowerInvariant()
        });

        return Convert.ToHexString(
            SHA256.HashData(
                Encoding.UTF8.GetBytes(payload)));
    }
}