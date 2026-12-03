
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using DailyChessPuzzleApi.Models.Games;

namespace DailyChessPuzzleApi.Services.Games;

public static class GameSessionOperationFingerprint
{
    public static string Create(
        GameSessionOperation operation)
    {
        ArgumentNullException.ThrowIfNull(operation);

        if (operation.OperationId == Guid.Empty)
        {
            throw new ArgumentException(
                "OperationId cannot be empty.",
                nameof(operation));
        }

        if (!Enum.IsDefined(operation.Type))
        {
            throw new ArgumentOutOfRangeException(
                nameof(operation));
        }

        if (operation.ExpectedMoveIndex is < 0)
        {
            throw new ArgumentOutOfRangeException(
                nameof(operation));
        }

        string? normalizedMove = null;

        if (operation.Type == GameSessionOperationType.Move)
        {
            if (string.IsNullOrWhiteSpace(operation.Move))
            {
                throw new ArgumentException(
                    "Move cannot be empty.",
                    nameof(operation));
            }

            normalizedMove = operation.Move
                .Trim()
                .ToLowerInvariant();
        }
        else if (operation.Move is not null)
        {
            throw new ArgumentException(
                "Hint operations cannot contain a move.",
                nameof(operation));
        }

        var payload = new
        {
            Type = (int)operation.Type,
            Move = normalizedMove,
            ExpectedMoveIndex = operation.ExpectedMoveIndex
        };

        string json = JsonSerializer.Serialize(payload);

        byte[] bytes = Encoding.UTF8.GetBytes(json);

        byte[] hash = SHA256.HashData(bytes);

        return Convert.ToHexString(hash);
    }
}
