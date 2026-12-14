using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Battle;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BattleProfileUpdaterTests
{
    private readonly BattleProfileUpdater updater = new();

    private static readonly DateTime Now =
        new(2026, 12, 14, 10, 0, 0, DateTimeKind.Utc);

    private static BattlePlayerProfile Profile()
    {
        return new BattlePlayerProfile
        {
            UserId = 1,
            Rating = 1200,
            PeakRating = 1200,
            CreatedAtUtc = Now,
            UpdatedAtUtc = Now
        };
    }

    private static BattlePlayerResult Result(
        BattleOutcome outcome,
        int ratingAfter = 1216)
    {
        return new BattlePlayerResult
        {
            Id = Guid.NewGuid(),
            MatchId = Guid.NewGuid(),
            UserId = 1,
            PlayerSlot = 1,
            Outcome = outcome,
            RatingBefore = 1200,
            RatingAfter = ratingAfter,
            RatingChange = ratingAfter - 1200,
            SolvedCount = 5,
            SkippedCount = 2,
            WrongMoves = 3,
            CorrectMoves = 10,
            CreatedAtUtc = Now
        };
    }

    [Theory]
    [InlineData(BattleMatchType.Ranked, BattleOutcome.Win)]
    [InlineData(BattleMatchType.Ranked, BattleOutcome.Loss)]
    [InlineData(BattleMatchType.Ranked, BattleOutcome.Draw)]
    [InlineData(BattleMatchType.RankedFriendly, BattleOutcome.Win)]
    [InlineData(BattleMatchType.RankedFriendly, BattleOutcome.Loss)]
    [InlineData(BattleMatchType.RankedFriendly, BattleOutcome.Draw)]
    [InlineData(BattleMatchType.Friendly, BattleOutcome.Win)]
    [InlineData(BattleMatchType.Friendly, BattleOutcome.Loss)]
    [InlineData(BattleMatchType.Friendly, BattleOutcome.Draw)]
    public void Only_correct_match_counter_is_incremented(
        BattleMatchType type, BattleOutcome outcome)
    {
        var profile = Profile();

        updater.Apply(
            profile, Result(outcome), type, Now);

        Assert.Equal(
            type == BattleMatchType.Ranked &&
            outcome == BattleOutcome.Win ? 1 : 0,
            profile.RankedWins);

        Assert.Equal(
            type == BattleMatchType.Ranked &&
            outcome == BattleOutcome.Loss ? 1 : 0,
            profile.RankedLosses);

        Assert.Equal(
            type == BattleMatchType.Ranked &&
            outcome == BattleOutcome.Draw ? 1 : 0,
            profile.RankedDraws);

        Assert.Equal(
            type == BattleMatchType.RankedFriendly &&
            outcome == BattleOutcome.Win ? 1 : 0,
            profile.RankedFriendlyWins);

        Assert.Equal(
            type == BattleMatchType.RankedFriendly &&
            outcome == BattleOutcome.Loss ? 1 : 0,
            profile.RankedFriendlyLosses);

        Assert.Equal(
            type == BattleMatchType.RankedFriendly &&
            outcome == BattleOutcome.Draw ? 1 : 0,
            profile.RankedFriendlyDraws);

        Assert.Equal(
            type == BattleMatchType.Friendly &&
            outcome == BattleOutcome.Win ? 1 : 0,
            profile.FriendlyWins);

        Assert.Equal(
            type == BattleMatchType.Friendly &&
            outcome == BattleOutcome.Loss ? 1 : 0,
            profile.FriendlyLosses);

        Assert.Equal(
            type == BattleMatchType.Friendly &&
            outcome == BattleOutcome.Draw ? 1 : 0,
            profile.FriendlyDraws);
    }

    [Theory]
    [InlineData(BattleMatchType.Ranked)]
    [InlineData(BattleMatchType.RankedFriendly)]
    public void Rated_win_updates_rating_and_peak(
        BattleMatchType type)
    {
        var profile = Profile();

        updater.Apply(
            profile,
            Result(BattleOutcome.Win, 1216),
            type, Now);

        Assert.Equal(1216, profile.Rating);
        Assert.Equal(1216, profile.PeakRating);
        Assert.Equal(1, profile.CurrentWinStreak);
        Assert.Equal(1, profile.BestWinStreak);
    }

    [Fact]
    public void Rating_loss_does_not_reduce_peak()
    {
        var profile = Profile();
        profile.PeakRating = 1500;

        updater.Apply(
            profile,
            Result(BattleOutcome.Loss, 1184),
            BattleMatchType.Ranked, Now);

        Assert.Equal(1184, profile.Rating);
        Assert.Equal(1500, profile.PeakRating);
    }

    [Theory]
    [InlineData(BattleOutcome.Win)]
    [InlineData(BattleOutcome.Loss)]
    [InlineData(BattleOutcome.Draw)]
    public void Unranked_match_preserves_rating_and_streak(
        BattleOutcome outcome)
    {
        var profile = Profile();

        profile.CurrentWinStreak = 3;
        profile.BestWinStreak = 5;

        updater.Apply(
            profile,
            Result(outcome, 1200),
            BattleMatchType.Friendly, Now);

        Assert.Equal(1200, profile.Rating);
        Assert.Equal(1200, profile.PeakRating);
        Assert.Equal(3, profile.CurrentWinStreak);
        Assert.Equal(5, profile.BestWinStreak);
    }

    [Theory]
    [InlineData(BattleOutcome.Loss)]
    [InlineData(BattleOutcome.Draw)]
    public void Rated_nonwin_resets_current_streak(
        BattleOutcome outcome)
    {
        var profile = Profile();

        profile.CurrentWinStreak = 4;
        profile.BestWinStreak = 6;

        updater.Apply(
            profile,
            Result(outcome, 1200),
            BattleMatchType.Ranked, Now);

        Assert.Equal(0, profile.CurrentWinStreak);
        Assert.Equal(6, profile.BestWinStreak);
    }

    [Fact]
    public void Ranked_and_ranked_friendly_share_win_streak()
    {
        var profile = Profile();

        updater.Apply(
            profile,
            Result(BattleOutcome.Win, 1216),
            BattleMatchType.Ranked, Now);

        updater.Apply(
            profile,
            Result(BattleOutcome.Win, 1224),
            BattleMatchType.RankedFriendly,
            Now.AddMinutes(5));

        Assert.Equal(2, profile.CurrentWinStreak);
        Assert.Equal(2, profile.BestWinStreak);
        Assert.Equal(1, profile.RankedWins);
        Assert.Equal(1, profile.RankedFriendlyWins);
        Assert.Equal(1224, profile.Rating);
    }

    [Fact]
    public void Best_streak_is_not_reduced_by_new_win()
    {
        var profile = Profile();

        profile.CurrentWinStreak = 1;
        profile.BestWinStreak = 10;

        updater.Apply(
            profile,
            Result(BattleOutcome.Win),
            BattleMatchType.Ranked, Now);

        Assert.Equal(2, profile.CurrentWinStreak);
        Assert.Equal(10, profile.BestWinStreak);
    }

    [Theory]
    [InlineData(BattleMatchType.Ranked)]
    [InlineData(BattleMatchType.RankedFriendly)]
    [InlineData(BattleMatchType.Friendly)]
    public void Completed_match_adds_puzzle_statistics(
        BattleMatchType type)
    {
        var profile = Profile();

        updater.Apply(
            profile,
            Result(BattleOutcome.Win),
            type, Now);

        Assert.Equal(5L, profile.TotalSolvedPuzzles);
        Assert.Equal(2L, profile.TotalSkippedPuzzles);
        Assert.Equal(3L, profile.TotalWrongMoves);
        Assert.Equal(10L, profile.TotalCorrectMoves);
    }

    [Fact]
    public void Statistics_accumulate_across_matches()
    {
        var profile = Profile();

        for (var i = 0; i < 3; i++)
        {
            updater.Apply(
                profile,
                Result(BattleOutcome.Win),
                BattleMatchType.Ranked,
                Now.AddMinutes(i * 5));
        }

        Assert.Equal(15L, profile.TotalSolvedPuzzles);
        Assert.Equal(6L, profile.TotalSkippedPuzzles);
        Assert.Equal(9L, profile.TotalWrongMoves);
        Assert.Equal(30L, profile.TotalCorrectMoves);
        Assert.Equal(3L, profile.Version);
    }

    [Theory]
    [InlineData(BattleMatchType.Ranked)]
    [InlineData(BattleMatchType.RankedFriendly)]
    [InlineData(BattleMatchType.Friendly)]
    public void Cancelled_match_does_not_modify_profile(
        BattleMatchType type)
    {
        var profile = Profile();

        profile.CurrentWinStreak = 3;
        profile.BestWinStreak = 5;
        profile.Version = 7;

        updater.Apply(
            profile,
            Result(BattleOutcome.Cancelled),
            type,
            Now.AddMinutes(10));

        Assert.Equal(1200, profile.Rating);
        Assert.Equal(1200, profile.PeakRating);
        Assert.Equal(3, profile.CurrentWinStreak);
        Assert.Equal(5, profile.BestWinStreak);
        Assert.Equal(0L, profile.TotalSolvedPuzzles);
        Assert.Equal(0L, profile.TotalSkippedPuzzles);
        Assert.Equal(0L, profile.TotalWrongMoves);
        Assert.Equal(0L, profile.TotalCorrectMoves);
        Assert.Equal(7L, profile.Version);
        Assert.Equal(Now, profile.UpdatedAtUtc);

        Assert.Equal(0,
            profile.RankedWins +
            profile.RankedLosses +
            profile.RankedDraws +
            profile.RankedFriendlyWins +
            profile.RankedFriendlyLosses +
            profile.RankedFriendlyDraws +
            profile.FriendlyWins +
            profile.FriendlyLosses +
            profile.FriendlyDraws);
    }

    [Fact]
    public void Completed_match_updates_timestamp_and_version()
    {
        var profile = Profile();
        profile.Version = 7;

        var completed = Now.AddMinutes(5);

        updater.Apply(
            profile,
            Result(BattleOutcome.Win),
            BattleMatchType.Ranked,
            completed);

        Assert.Equal(8L, profile.Version);
        Assert.Equal(completed, profile.UpdatedAtUtc);
    }
}