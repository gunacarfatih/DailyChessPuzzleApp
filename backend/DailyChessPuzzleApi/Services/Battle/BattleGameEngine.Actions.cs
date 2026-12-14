using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class BattleGameEngine
{
    public decimal ApplySkip(
        BattleSession session,
        int userId,
        DateTime nowUtc)
    {
        var player = GetPlayer(session, userId);

        EnsurePlayable(session, player, nowUtc);

        var puzzle = GetCurrentPuzzle(session, player);

        var penalty = scoring.GetSkipPenalty(
            puzzle.Rating);

        player.Score = scoring.ApplySkip(
            player.Score,
            puzzle.Rating);

        player.SkippedCount++;
        player.LastActionAtUtc = nowUtc;

        AdvancePlayer(player);

        return penalty;
    }

    public void ApplyForfeit(
        BattleSession session,
        int userId,
        DateTime nowUtc)
    {
        var player = GetPlayer(session, userId);
        var opponent = GetOpponent(session, userId);

        if (session.Status != BattleMatchStatus.Active ||
            session.DeadlineUtc is null ||
            nowUtc >= session.DeadlineUtc.Value)
        {
            throw new InvalidOperationException(
                "Battle forfeit is not allowed.");
        }

        player.IsForfeited = true;
        player.LastActionAtUtc = nowUtc;

        session.Status = BattleMatchStatus.Completed;
        session.WinnerUserId = opponent.UserId;
        session.CompletedAtUtc = nowUtc;

        session.CompletionReason =
            BattleCompletionReason.PlayerForfeit;
    }
}