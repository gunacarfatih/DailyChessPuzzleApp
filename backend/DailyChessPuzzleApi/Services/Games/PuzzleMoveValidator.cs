using System.Collections.Immutable;

namespace DailyChessPuzzleApi.Services.Games;

public sealed class PuzzleMoveValidator
{
    public bool IsValidMoveIndex(
        ImmutableArray<string> moves,
        int currentMoveIndex)
    {
        return !moves.IsDefaultOrEmpty &&
               currentMoveIndex >= 0 &&
               currentMoveIndex < moves.Length;
    }

    public bool IsCorrectMove(
        ImmutableArray<string> moves,
        int currentMoveIndex,
        string? submittedMove)
    {
        if (!IsValidMoveIndex(moves, currentMoveIndex) ||
            string.IsNullOrWhiteSpace(submittedMove))
        {
            return false;
        }

        return string.Equals(
            moves[currentMoveIndex],
            submittedMove.Trim(),
            StringComparison.OrdinalIgnoreCase);
    }
}