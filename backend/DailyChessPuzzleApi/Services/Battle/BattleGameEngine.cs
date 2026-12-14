using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Services.Games;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class BattleGameEngine(
    BattleScoringService scoring,
    PuzzleMoveValidator moveValidator)
{
    public BattlePlayerState GetPlayer(
        BattleSession session,
        int userId)
    {
        if (session.PlayerA.UserId == userId)
            return session.PlayerA;

        if (session.PlayerB.UserId == userId)
            return session.PlayerB;

        throw new InvalidOperationException(
            "User is not a Battle participant.");
    }

    public BattlePlayerState GetOpponent(
        BattleSession session,
        int userId)
    {
        if (session.PlayerA.UserId == userId)
            return session.PlayerB;

        if (session.PlayerB.UserId == userId)
            return session.PlayerA;

        throw new InvalidOperationException(
            "User is not a Battle participant.");
    }

    public BattlePuzzleEntry GetCurrentPuzzle(
        BattleSession session,
        BattlePlayerState player)
    {
        if (player.PuzzlePosition < 0 ||
            player.PuzzlePosition >= session.Puzzles.Count)
        {
            throw new InvalidOperationException(
                "Battle puzzle is unavailable.");
        }

        var puzzle = session.Puzzles[player.PuzzlePosition];

        if (puzzle.Position != player.PuzzlePosition)
        {
            throw new InvalidOperationException(
                "Invalid Battle puzzle sequence.");
        }

        return puzzle;
    }

    public BattleMoveResult ApplyMove(
        BattleSession session,
        int userId,
        CachedPuzzle puzzle,
        string move,
        DateTime nowUtc)
    {
        var player = GetPlayer(session, userId);

        EnsurePlayable(session, player, nowUtc);

        var entry = GetCurrentPuzzle(session, player);

        if (entry.PuzzleId != puzzle.Id ||
            entry.Rating != puzzle.Rating ||
            !puzzle.IsActive)
        {
            throw new InvalidOperationException(
                "Battle puzzle mismatch.");
        }

        if (!moveValidator.IsValidMoveIndex(
            puzzle.Moves,
            player.CurrentMoveIndex))
        {
            throw new InvalidOperationException(
                "Invalid Battle move index.");
        }

        player.LastActionAtUtc = nowUtc;

        var isCorrect = moveValidator.IsCorrectMove(
            puzzle.Moves,
            player.CurrentMoveIndex,
            move);

        if (!isCorrect)
        {
            player.WrongMoves++;
            player.CurrentPuzzleWrongMoves++;

            return new BattleMoveResult(
                false,
                false,
                null,
                0m);
        }

        player.CorrectMoves++;

        var nextIndex = player.CurrentMoveIndex + 1;

        if (nextIndex >= puzzle.Moves.Length)
        {
            var awardedScore =
                scoring.GetSolvedPuzzleScore(
                    entry.Rating,
                    player.CurrentPuzzleWrongMoves);

            player.Score = scoring.ApplySolvedPuzzle(
                player.Score,
                entry.Rating,
                player.CurrentPuzzleWrongMoves);

            player.SolvedCount++;

            AdvancePlayer(player);

            return new BattleMoveResult(
                true,
                true,
                null,
                awardedScore);
        }

        var opponentMove = puzzle.Moves[nextIndex];

        player.CurrentMoveIndex += 2;

        return new BattleMoveResult(
            true,
            false,
            opponentMove,
            0m);
    }

    private static void EnsurePlayable(
        BattleSession session,
        BattlePlayerState player,
        DateTime nowUtc)
    {
        if (session.Status != BattleMatchStatus.Active ||
            session.IsFinalized ||
            session.DeadlineUtc is null ||
            nowUtc >= session.DeadlineUtc.Value ||
            player.IsForfeited ||
            !player.IsConnected ||
            player.IsPuzzleSequenceExhausted)
        {
            throw new InvalidOperationException(
                "Battle action is not allowed.");
        }
    }

    private static void AdvancePlayer(
        BattlePlayerState player)
    {
        player.PuzzlePosition++;
        player.CurrentMoveIndex = 1;
        player.CurrentPuzzleWrongMoves = 0;
    }
}