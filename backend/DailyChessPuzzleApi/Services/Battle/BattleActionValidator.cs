using System.Text.RegularExpressions;
using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public static partial class BattleActionValidator
{
    [GeneratedRegex(
        @"\A[a-h][1-8][a-h][1-8][qrbn]?\z",
        RegexOptions.CultureInvariant)]
    private static partial Regex UciMoveRegex();

    public static void Validate(
        BattleActionRequest request)
    {
        if (request.OperationId == Guid.Empty ||
            request.Version < 0 ||
            !Enum.IsDefined(request.Action))
        {
            throw new AppException(
                400, "BATTLE_INVALID_ACTION");
        }

        if (request.Action == BattleActionType.Forfeit)
        {
            if (!string.IsNullOrWhiteSpace(request.Move))
            {
                throw new AppException(
                    400, "BATTLE_INVALID_ACTION");
            }

            return;
        }

        if (request.PuzzleId <= 0 ||
            request.PuzzlePosition < 0 ||
            request.CurrentMoveIndex < 1)
        {
            throw new AppException(
                400, "BATTLE_INVALID_PUZZLE");
        }

        if (request.Action == BattleActionType.Move)
        {
            var move = request.Move?
                .Trim()
                .ToLowerInvariant();

            if (move is null ||
                !UciMoveRegex().IsMatch(move) ||
                move[..2] == move.Substring(2, 2))
            {
                throw new AppException(
                    400, "BATTLE_INVALID_MOVE");
            }
        }
        else if (!string.IsNullOrWhiteSpace(request.Move))
        {
            throw new AppException(
                400, "BATTLE_INVALID_ACTION");
        }
    }
}