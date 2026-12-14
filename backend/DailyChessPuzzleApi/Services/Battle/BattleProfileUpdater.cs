using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleProfileUpdater
{
    public void Apply(
        BattlePlayerProfile profile,
        BattlePlayerResult result,
        BattleMatchType matchType,
        DateTime nowUtc)
    {
        if (result.Outcome == BattleOutcome.Cancelled)
            return;

        if (BattleMatchTypeRules.IsRated(matchType))
        {
            profile.Rating = result.RatingAfter;

            profile.PeakRating = Math.Max(
                profile.PeakRating,
                profile.Rating);

            if (result.Outcome == BattleOutcome.Win)
            {
                profile.CurrentWinStreak++;

                profile.BestWinStreak = Math.Max(
                    profile.BestWinStreak,
                    profile.CurrentWinStreak);
            }
            else
            {
                profile.CurrentWinStreak = 0;
            }
        }

        switch (matchType, result.Outcome)
        {
            case (BattleMatchType.Ranked, BattleOutcome.Win):
                profile.RankedWins++;
                break;

            case (BattleMatchType.Ranked, BattleOutcome.Loss):
                profile.RankedLosses++;
                break;

            case (BattleMatchType.Ranked, BattleOutcome.Draw):
                profile.RankedDraws++;
                break;

            case (BattleMatchType.RankedFriendly, BattleOutcome.Win):
                profile.RankedFriendlyWins++;
                break;

            case (BattleMatchType.RankedFriendly, BattleOutcome.Loss):
                profile.RankedFriendlyLosses++;
                break;

            case (BattleMatchType.RankedFriendly, BattleOutcome.Draw):
                profile.RankedFriendlyDraws++;
                break;

            case (BattleMatchType.Friendly, BattleOutcome.Win):
                profile.FriendlyWins++;
                break;

            case (BattleMatchType.Friendly, BattleOutcome.Loss):
                profile.FriendlyLosses++;
                break;

            case (BattleMatchType.Friendly, BattleOutcome.Draw):
                profile.FriendlyDraws++;
                break;
        }

        profile.TotalSolvedPuzzles += result.SolvedCount;
        profile.TotalSkippedPuzzles += result.SkippedCount;
        profile.TotalWrongMoves += result.WrongMoves;
        profile.TotalCorrectMoves += result.CorrectMoves;

        profile.UpdatedAtUtc = nowUtc;
        profile.Version++;
    }
}