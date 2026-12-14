using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattlePuzzleSequenceService(
    IBattlePuzzleSelector selector)
{
    public async Task<bool> EnsurePuzzleAsync(
        BattleSession session,
        BattlePlayerState player,
        DateOnly puzzleDate,
        CancellationToken cancellationToken = default)
    {
        if (player.PuzzlePosition < 0 ||
            player.PuzzlePosition > session.Puzzles.Count)
        {
            throw new InvalidOperationException(
                "Invalid Battle puzzle position.");
        }

        if (player.PuzzlePosition < session.Puzzles.Count)
        {
            player.IsPuzzleSequenceExhausted = false;
            return true;
        }

        var usedIds = session.Puzzles
            .Select(p => p.PuzzleId)
            .ToArray();

        var next = await selector.SelectNextAsync(
            session.Puzzles.Count,
            usedIds,
            puzzleDate,
            cancellationToken);

        if (next is null)
        {
            player.IsPuzzleSequenceExhausted = true;
            return false;
        }

        session.Puzzles.Add(next);

        player.IsPuzzleSequenceExhausted = false;

        return true;
    }
}