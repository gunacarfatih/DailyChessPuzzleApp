using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleEloService(
    IOptions<BattleSettings> options)
{
    public double GetExpectedScore(
        int playerRating,
        int opponentRating)
    {
        ArgumentOutOfRangeException.ThrowIfNegative(
            playerRating);

        ArgumentOutOfRangeException.ThrowIfNegative(
            opponentRating);

        var difference =
            (double)opponentRating - playerRating;

        return 1d /
            (1d + Math.Pow(10d, difference / 400d));
    }

    public int GetKFactor(BattleMatchType matchType)
    {
        return matchType switch
        {
            BattleMatchType.Ranked =>
                options.Value.EloKFactor,

            BattleMatchType.RankedFriendly =>
                options.Value.FriendlyEloKFactor,

            BattleMatchType.Friendly => 0,

            _ => throw new ArgumentOutOfRangeException(
                nameof(matchType))
        };
    }

    public int CalculateChange(
        int playerRating,
        int opponentRating,
        BattleOutcome outcome,
        BattleMatchType matchType)
    {
        if (!Enum.IsDefined(outcome) ||
            !Enum.IsDefined(matchType))
        {
            throw new ArgumentOutOfRangeException();
        }

        ArgumentOutOfRangeException.ThrowIfNegative(
            playerRating);

        ArgumentOutOfRangeException.ThrowIfNegative(
            opponentRating);

        if (outcome == BattleOutcome.Cancelled ||
            !BattleMatchTypeRules.IsRated(matchType))
        {
            return 0;
        }

        var actual = outcome switch
        {
            BattleOutcome.Win => 1d,
            BattleOutcome.Draw => 0.5d,
            BattleOutcome.Loss => 0d,
            _ => throw new ArgumentOutOfRangeException()
        };

        var expected = GetExpectedScore(
            playerRating,
            opponentRating);

        return (int)Math.Round(
            GetKFactor(matchType) *
            (actual - expected),
            MidpointRounding.AwayFromZero);
    }
}