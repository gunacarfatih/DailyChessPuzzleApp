using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleOutcomeResolver
{
    public BattleOutcome Resolve(
        BattleScoreSnapshot player,
        BattleScoreSnapshot opponent)
    {
        var comparison =
            player.Score.CompareTo(opponent.Score);

        if (comparison != 0)
            return FromComparison(comparison);

        comparison = player.SolvedCount.CompareTo(
            opponent.SolvedCount);

        if (comparison != 0)
            return FromComparison(comparison);

        comparison = opponent.SkippedCount.CompareTo(
            player.SkippedCount);

        if (comparison != 0)
            return FromComparison(comparison);

        comparison = opponent.WrongMoves.CompareTo(
            player.WrongMoves);

        return FromComparison(comparison);
    }

    private static BattleOutcome FromComparison(int value)
    {
        return value switch
        {
            > 0 => BattleOutcome.Win,
            < 0 => BattleOutcome.Loss,
            _ => BattleOutcome.Draw
        };
    }
}