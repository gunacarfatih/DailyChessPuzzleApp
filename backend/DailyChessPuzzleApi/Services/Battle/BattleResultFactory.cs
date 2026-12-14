using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleResultFactory(
    BattleEloService elo)
{
    public BattlePlayerResult Create(
        BattleSession session,
        BattlePlayerState player,
        BattlePlayerState opponent,
        int playerSlot,
        int? persistedUserId,
        int currentRating,
        int opponentRating)
    {
        var outcome = ResolveOutcome(
            session, player.UserId);

        var change = elo.CalculateChange(
            currentRating,
            opponentRating,
            outcome,
            session.Type);

        var nextRating = (int)Math.Clamp(
            (long)currentRating + change,
            0L,
            int.MaxValue);

        return new BattlePlayerResult
        {
            Id = Guid.NewGuid(),
            MatchId = session.Id,
            UserId = persistedUserId,
            PlayerSlot = playerSlot,
            Outcome = outcome,
            Score = player.Score,
            SolvedCount = player.SolvedCount,
            SkippedCount = player.SkippedCount,
            WrongMoves = player.WrongMoves,
            CorrectMoves = player.CorrectMoves,
            RatingBefore = currentRating,
            RatingAfter = nextRating,
            RatingChange = nextRating - currentRating,
            IsForfeit = player.IsForfeited,
            CreatedAtUtc = session.CompletedAtUtc
                ?? throw new InvalidOperationException(
                    "Battle completion time is missing.")
        };
    }

    private static BattleOutcome ResolveOutcome(
        BattleSession session,
        int userId)
    {
        if (session.Status == BattleMatchStatus.Cancelled)
            return BattleOutcome.Cancelled;

        if (session.Status != BattleMatchStatus.Completed)
        {
            throw new InvalidOperationException(
                "Battle match is not completed.");
        }

        if (session.WinnerUserId is null)
            return BattleOutcome.Draw;

        return session.WinnerUserId == userId
            ? BattleOutcome.Win
            : BattleOutcome.Loss;
    }
}