using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleCompletionService(
    BattleOutcomeResolver outcomes)
{
    public bool TryComplete(
        BattleSession session,
        DateTime nowUtc)
    {
        if (session.Status != BattleMatchStatus.Active)
            return false;

        if (session.DeadlineUtc is null)
            return false;

        if (!session.PlayerA.IsConnected &&
            !session.PlayerB.IsConnected)
        {
            Cancel(
                session,
                BattleCompletionReason.BothDisconnected,
                nowUtc);

            return true;
        }

        if (HasReconnectExpired(session.PlayerA, nowUtc) &&
            session.PlayerA.ReconnectDeadlineUtc
                <= session.DeadlineUtc)
        {
            CompleteForfeit(
                session,
                session.PlayerA,
                session.PlayerB,
                session.PlayerA.ReconnectDeadlineUtc!.Value);

            return true;
        }

        if (HasReconnectExpired(session.PlayerB, nowUtc) &&
            session.PlayerB.ReconnectDeadlineUtc
                <= session.DeadlineUtc)
        {
            CompleteForfeit(
                session,
                session.PlayerB,
                session.PlayerA,
                session.PlayerB.ReconnectDeadlineUtc!.Value);

            return true;
        }

        var expired = nowUtc >= session.DeadlineUtc.Value;

        var exhausted =
            session.PlayerA.IsPuzzleSequenceExhausted &&
            session.PlayerB.IsPuzzleSequenceExhausted &&
            session.PlayerA.PuzzlePosition ==
                session.Puzzles.Count &&
            session.PlayerB.PuzzlePosition ==
                session.Puzzles.Count;

        if (!expired && !exhausted)
            return false;

        var outcome = outcomes.Resolve(
            Snapshot(session.PlayerA),
            Snapshot(session.PlayerB));

        session.WinnerUserId = outcome switch
        {
            BattleOutcome.Win => session.PlayerA.UserId,
            BattleOutcome.Loss => session.PlayerB.UserId,
            _ => null
        };

        session.Status = BattleMatchStatus.Completed;

        session.CompletedAtUtc = expired
            ? session.DeadlineUtc.Value
            : nowUtc;

        session.CompletionReason = expired
            ? BattleCompletionReason.TimeExpired
            : BattleCompletionReason.PuzzlePoolExhausted;

        return true;
    }

    public void Cancel(
        BattleSession session,
        BattleCompletionReason reason,
        DateTime nowUtc)
    {
        if (session.Status is BattleMatchStatus.Completed
            or BattleMatchStatus.Cancelled)
        {
            return;
        }

        if (reason is not
            (BattleCompletionReason.BothDisconnected or
             BattleCompletionReason.ServerFailure))
        {
            throw new ArgumentOutOfRangeException(
                nameof(reason));
        }

        session.Status = BattleMatchStatus.Cancelled;
        session.WinnerUserId = null;
        session.CompletedAtUtc = nowUtc;
        session.CompletionReason = reason;
    }

    private static bool HasReconnectExpired(
        BattlePlayerState player,
        DateTime nowUtc)
    {
        return !player.IsConnected &&
            player.ReconnectDeadlineUtc.HasValue &&
            nowUtc >= player.ReconnectDeadlineUtc.Value;
    }

    private static void CompleteForfeit(
        BattleSession session,
        BattlePlayerState loser,
        BattlePlayerState winner,
        DateTime nowUtc)
    {
        loser.IsForfeited = true;

        session.Status = BattleMatchStatus.Completed;
        session.WinnerUserId = winner.UserId;
        session.CompletedAtUtc = nowUtc;

        session.CompletionReason =
            BattleCompletionReason.ReconnectTimeout;
    }

    private static BattleScoreSnapshot Snapshot(
        BattlePlayerState player)
    {
        return new BattleScoreSnapshot(
            player.Score,
            player.SolvedCount,
            player.SkippedCount,
            player.WrongMoves);
    }
}