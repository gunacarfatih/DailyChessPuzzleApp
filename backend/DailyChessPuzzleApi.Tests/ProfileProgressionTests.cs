using System;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class ProfileProgressionTests
{
    [Theory]
    [InlineData(0, false, false, 150)]
    [InlineData(0, false, true, 125)]
    [InlineData(0, true, false, 125)]
    [InlineData(0, true, true, 100)]
    [InlineData(25, false, false, 175)]
    [InlineData(25, false, true, 150)]
    [InlineData(25, true, false, 150)]
    [InlineData(25, true, true, 125)]
    [InlineData(50, false, false, 200)]
    [InlineData(50, false, true, 175)]
    [InlineData(50, true, false, 175)]
    [InlineData(50, true, true, 150)]
    public void AwardXp_applies_base_difficulty_and_clean_play_bonus(
        int difficultyBonus,
        bool hasWrongMoves,
        bool usedHint,
        int expected)
    {
        Assert.Equal(expected, ProfileProgression.AwardXp(
            difficultyBonus,
            hasWrongMoves ? 1 : 0,
            usedHint));
    }

    [Theory]
    [InlineData(999, "Kolay", 0)]
    [InlineData(1000, "Kolay", 0)]
    [InlineData(1001, "Orta", 25)]
    [InlineData(1999, "Orta", 25)]
    [InlineData(2000, "Orta", 25)]
    [InlineData(2001, "Zor", 50)]
    public void Difficulty_uses_shared_rating_band(
        int rating,
        string name,
        int expected)
    {
        Assert.Equal(name, PuzzleDifficulty.NameFor(rating));
        Assert.Equal(expected, ProfileProgression.DifficultyBonus(rating));
    }

    [Theory]
    [InlineData(1, 0L)]
    [InlineData(2, 200L)]
    [InlineData(3, 450L)]
    [InlineData(4, 750L)]
    [InlineData(5, 1100L)]
    [InlineData(6, 1500L)]
    [InlineData(10, 3600L)]
    [InlineData(20, 12350L)]
    [InlineData(30, 26100L)]
    [InlineData(50, 68600L)]
    [InlineData(75, 149850L)]
    [InlineData(100, 262350L)]
    public void XpForLevel_returns_expected_threshold(
        int level,
        long expected)
    {
        Assert.Equal(expected, ProfileProgression.XpForLevel(level));
    }

    [Theory]
    [InlineData(-100, 1)]
    [InlineData(0, 1)]
    [InlineData(199, 1)]
    [InlineData(200, 2)]
    [InlineData(449, 2)]
    [InlineData(450, 3)]
    [InlineData(749, 3)]
    [InlineData(750, 4)]
    [InlineData(1099, 4)]
    [InlineData(1100, 5)]
    [InlineData(1499, 5)]
    [InlineData(1500, 6)]
    [InlineData(3599, 9)]
    [InlineData(3600, 10)]
    [InlineData(12349, 19)]
    [InlineData(12350, 20)]
    [InlineData(26099, 29)]
    [InlineData(26100, 30)]
    [InlineData(68599, 49)]
    [InlineData(68600, 50)]
    [InlineData(262349, 99)]
    [InlineData(262350, 100)]
    public void LevelFor_uses_progression_thresholds(
        int xp,
        int expected)
    {
        Assert.Equal(expected, ProfileProgression.LevelFor(xp));
    }

    [Theory]
    [InlineData(-100, 0.0)]
    [InlineData(0, 0.0)]
    [InlineData(100, 0.5)]
    [InlineData(199, 0.995)]
    [InlineData(200, 0.0)]
    [InlineData(325, 0.5)]
    [InlineData(449, 0.996)]
    [InlineData(450, 0.0)]
    [InlineData(600, 0.5)]
    [InlineData(750, 0.0)]
    public void LevelProgressFor_returns_expected_fraction(
        int xp,
        double expected)
    {
        Assert.Equal(
            expected,
            ProfileProgression.LevelProgressFor(xp),
            10);
    }

    [Theory]
    [InlineData(0)]
    [InlineData(-1)]
    public void XpForLevel_rejects_invalid_levels(int level)
    {
        Assert.Throws<ArgumentOutOfRangeException>(
            () => ProfileProgression.XpForLevel(level));
    }

    [Fact]
    public void XpForLevel_throws_on_numeric_overflow()
    {
        Assert.Throws<OverflowException>(
            () => ProfileProgression.XpForLevel(int.MaxValue));
    }

    [Fact]
    public void LevelFor_handles_maximum_integer_xp()
    {
        var xp = int.MaxValue;
        var level = ProfileProgression.LevelFor(xp);

        Assert.True(ProfileProgression.XpForLevel(level) <= xp);
        Assert.True(ProfileProgression.XpForLevel(level + 1) > xp);
    }

    [Fact]
    public void LevelProgressFor_handles_maximum_integer_xp()
    {
        var progress = ProfileProgression.LevelProgressFor(int.MaxValue);

        Assert.True(progress >= 0d);
        Assert.True(progress < 1d);
    }

    [Fact]
    public void Level_thresholds_are_consistent()
    {
        for (var level = 1; level <= 1000; level++)
        {
            var currentXp = ProfileProgression.XpForLevel(level);
            var nextXp = ProfileProgression.XpForLevel(level + 1);

            Assert.Equal(
                200L + 50L * (level - 1),
                nextXp - currentXp);

            Assert.Equal(
                level,
                ProfileProgression.LevelFor((int)currentXp));

            Assert.Equal(
                level,
                ProfileProgression.LevelFor((int)(nextXp - 1)));

            Assert.Equal(
                level + 1,
                ProfileProgression.LevelFor((int)nextXp));
        }
    }

    [Theory]
    [InlineData(1, "Bronze")]
    [InlineData(9, "Bronze")]
    [InlineData(10, "Silver")]
    [InlineData(19, "Silver")]
    [InlineData(20, "Gold")]
    [InlineData(29, "Gold")]
    [InlineData(30, "Platinum")]
    [InlineData(39, "Platinum")]
    [InlineData(40, "Diamond")]
    [InlineData(49, "Diamond")]
    [InlineData(50, "Master")]
    [InlineData(74, "Master")]
    [InlineData(75, "Grandmaster")]
    [InlineData(99, "Grandmaster")]
    [InlineData(100, "Legend")]
    [InlineData(101, "Legend")]
    [InlineData(int.MaxValue, "Legend")]
    public void RankFor_uses_expected_level_thresholds(
    int level,
    string expected)
    {
        Assert.Equal(expected, ProfileProgression.RankFor(level));
    }

    [Theory]
    [InlineData(1, "Bronze")]
    [InlineData(10, "Silver")]
    [InlineData(20, "Gold")]
    [InlineData(30, "Platinum")]
    [InlineData(40, "Diamond")]
    [InlineData(50, "Master")]
    [InlineData(75, "Grandmaster")]
    [InlineData(100, "Legend")]
    public void RankFor_is_consistent_with_xp_progression(
        int level,
        string expected)
    {
        var xp = (int)ProfileProgression.XpForLevel(level);
        var calculatedLevel = ProfileProgression.LevelFor(xp);

        Assert.Equal(level, calculatedLevel);
        Assert.Equal(
            expected,
            ProfileProgression.RankFor(calculatedLevel));
    }

    [Theory]
    [InlineData(10, "Bronze")]
    [InlineData(20, "Silver")]
    [InlineData(30, "Gold")]
    [InlineData(40, "Platinum")]
    [InlineData(50, "Diamond")]
    [InlineData(75, "Master")]
    [InlineData(100, "Grandmaster")]
    public void RankFor_does_not_unlock_rank_before_xp_threshold(
        int requiredLevel,
        string previousRank)
    {
        var xp = (int)ProfileProgression.XpForLevel(requiredLevel) - 1;
        var level = ProfileProgression.LevelFor(xp);

        Assert.Equal(requiredLevel - 1, level);
        Assert.Equal(previousRank, ProfileProgression.RankFor(level));
    }

    private static readonly DateOnly StreakToday = new(2024, 4, 15);

    private static ProfileProgress DailyRow(
        DateOnly date, int wrongMoves = 0, bool usedHint = false)
        => new()
        {
            Kind = "daily",
            PlayedOn = date,
            WrongMoves = wrongMoves,
            UsedHint = usedHint
        };

    private static ProfileProgress[] DailyRun(DateOnly end, int length)
        => Enumerable.Range(0, length)
            .Select(i => DailyRow(end.AddDays(-i)))
            .ToArray();

    [Fact]
    public void Streak_empty_history_returns_zero()
    {
        Assert.Equal(new StreakResult(0, 0, null, 0, 0),
            StreakCalculator.Calculate(Array.Empty<ProfileProgress>(), StreakToday));
    }

    [Theory]
    [InlineData(0, 1)]
    [InlineData(1, 1)]
    [InlineData(2, 0)]
    [InlineData(30, 0)]
    public void Streak_single_day_respects_expiration(int daysAgo, int current)
    {
        var date = StreakToday.AddDays(-daysAgo);
        Assert.Equal(new StreakResult(current, 1, date, 0, 1),
            StreakCalculator.Calculate(new[] { DailyRow(date) }, StreakToday));
    }

    [Fact]
    public void Streak_restarts_after_gap_and_preserves_best()
    {
        var rows = DailyRun(StreakToday.AddDays(-3), 7)
            .Append(DailyRow(StreakToday));
        Assert.Equal(new StreakResult(1, 7, StreakToday, 100, 1),
            StreakCalculator.Calculate(rows, StreakToday));
    }

    [Theory]
    [InlineData(1, 0)]
    [InlineData(3, 0)]
    [InlineData(6, 0)]
    [InlineData(7, 100)]
    [InlineData(8, 100)]
    [InlineData(29, 100)]
    [InlineData(30, 600)]
    [InlineData(31, 600)]
    [InlineData(100, 600)]
    public void Streak_consecutive_days_award_expected_xp(int length, int xp)
    {
        Assert.Equal(new StreakResult(length, length, StreakToday, xp, length),
            StreakCalculator.Calculate(DailyRun(StreakToday, length), StreakToday));
    }

    [Fact]
    public void Streak_duplicate_days_count_once()
    {
        var rows = DailyRun(StreakToday, 3)
            .Concat(DailyRun(StreakToday, 3));
        Assert.Equal(new StreakResult(3, 3, StreakToday, 0, 3),
            StreakCalculator.Calculate(rows, StreakToday));
    }

    [Fact]
    public void Streak_bonus_only_does_not_start_streak()
    {
        var rows = new[] { new ProfileProgress { Kind = "bonus", PlayedOn = StreakToday } };
        Assert.Equal(new StreakResult(0, 0, null, 0, 0),
            StreakCalculator.Calculate(rows, StreakToday));
    }

    [Fact]
    public void Streak_bonus_does_not_fill_missing_daily_date()
    {
        var rows = new[]
        {
            DailyRow(StreakToday.AddDays(-2)),
            new ProfileProgress { Kind = "bonus", PlayedOn = StreakToday.AddDays(-1) },
            DailyRow(StreakToday)
        };
        Assert.Equal(new StreakResult(1, 1, StreakToday, 0, 1),
            StreakCalculator.Calculate(rows, StreakToday));
    }

    [Theory]
    [InlineData(0, false)]
    [InlineData(1, false)]
    [InlineData(0, true)]
    [InlineData(3, true)]
    public void Streak_counts_successful_solves_regardless_of_assistance(
        int wrongMoves, bool usedHint)
    {
        var rows = new[] { DailyRow(StreakToday, wrongMoves, usedHint) };
        Assert.Equal(new StreakResult(1, 1, StreakToday, 0, 1),
            StreakCalculator.Calculate(rows, StreakToday));
    }

    [Fact]
    public void Streak_future_only_returns_zero()
    {
        Assert.Equal(new StreakResult(0, 0, null, 0, 0),
            StreakCalculator.Calculate(new[] { DailyRow(StreakToday.AddDays(1)) }, StreakToday));
    }

    [Fact]
    public void Streak_future_days_cannot_unlock_reward()
    {
        var rows = DailyRun(StreakToday, 6).Append(DailyRow(StreakToday.AddDays(1)));
        Assert.Equal(new StreakResult(6, 6, StreakToday, 0, 6),
            StreakCalculator.Calculate(rows, StreakToday));
    }

    [Fact]
    public void Streak_out_of_order_dates_are_sorted()
    {
        var rows = new[]
        {
            DailyRow(StreakToday),
            DailyRow(StreakToday.AddDays(-2)),
            DailyRow(StreakToday.AddDays(-1))
        };
        Assert.Equal(new StreakResult(3, 3, StreakToday, 0, 3),
            StreakCalculator.Calculate(rows, StreakToday));
    }

    [Fact]
    public void Streak_multiple_islands_preserve_longest_run()
    {
        var rows = DailyRun(StreakToday.AddDays(-20), 30)
            .Concat(DailyRun(StreakToday.AddDays(-5), 4))
            .Concat(DailyRun(StreakToday, 2));
        Assert.Equal(new StreakResult(2, 30, StreakToday, 600, 2),
            StreakCalculator.Calculate(rows, StreakToday));
    }

    [Theory]
    [InlineData(7, 100)]
    [InlineData(30, 600)]
    public void Streak_expired_run_preserves_latest_best_and_reward(int length, int xp)
    {
        var end = StreakToday.AddDays(-2);
        Assert.Equal(new StreakResult(0, length, end, xp, length),
            StreakCalculator.Calculate(DailyRun(end, length), StreakToday));
    }

    [Theory]
    [InlineData(2024, 4, 1)]
    [InlineData(2025, 1, 1)]
    [InlineData(2024, 3, 1)]
    [InlineData(2023, 3, 1)]
    public void Streak_continues_across_calendar_boundaries(int year, int month, int day)
    {
        var end = new DateOnly(year, month, day);
        Assert.Equal(new StreakResult(3, 3, end, 0, 3),
            StreakCalculator.Calculate(DailyRun(end, 3), end));
    }

    [Theory]
    [InlineData(0, 0)]
    [InlineData(6, 0)]
    [InlineData(7, 100)]
    [InlineData(29, 100)]
    [InlineData(30, 600)]
    [InlineData(int.MaxValue, 600)]
    public void Streak_milestone_xp_uses_thresholds(int best, int expected)
    {
        Assert.Equal(expected, StreakCalculator.CalculateMilestoneXp(best));
    }

    [Theory]
    [InlineData(-1)]
    [InlineData(int.MinValue)]
    public void Streak_milestone_xp_rejects_negative_values(int best)
    {
        Assert.Throws<ArgumentOutOfRangeException>(
            () => StreakCalculator.CalculateMilestoneXp(best));
    }

    [Fact]
    public void Streak_calculator_rejects_null_history()
    {
        Assert.Throws<ArgumentNullException>(
            () => StreakCalculator.Calculate(null!, StreakToday));
    }

    [Fact]
    public void Stored_streak_null_returns_zero_for_all_metrics()
    {
        Assert.Equal(0, UserStreakService.GetCurrentStreak(null, StreakToday));
        Assert.Equal(0, UserStreakService.GetBestStreak(null));
        Assert.Equal(0, UserStreakService.GetRewardXp(null));
    }

    [Fact]
    public void Stored_streak_without_last_date_returns_zero()
    {
        Assert.Equal(0, UserStreakService.GetCurrentStreak(new UserStreak(), StreakToday));
    }

    [Theory]
    [InlineData(-1, 0)]
    [InlineData(0, 7)]
    [InlineData(1, 7)]
    [InlineData(2, 0)]
    [InlineData(100, 0)]
    public void Stored_streak_current_respects_date(int daysAgo, int expected)
    {
        var streak = new UserStreak
        {
            CurrentStreak = 7,
            BestStreak = 7,
            LastSolvedOn = StreakToday.AddDays(-daysAgo),
            SevenDayRewardedAtUtc = new DateTime(2024, 1, 7, 0, 0, 0, DateTimeKind.Utc)
        };
        Assert.Equal(expected, UserStreakService.GetCurrentStreak(streak, StreakToday));
        Assert.Equal(7, UserStreakService.GetBestStreak(streak));
        Assert.Equal(100, UserStreakService.GetRewardXp(streak));
        Assert.Equal(7, streak.CurrentStreak);
    }

    [Theory]
    [InlineData(6, 0)]
    [InlineData(7, 100)]
    [InlineData(29, 100)]
    [InlineData(30, 600)]
    [InlineData(100, 600)]
    public void Stored_streak_expiration_does_not_remove_rewards(int best, int xp)
    {
        var seven = new DateTime(2024, 1, 7, 0, 0, 0, DateTimeKind.Utc);
        var streak = new UserStreak
        {
            CurrentStreak = 1,
            BestStreak = best,
            LastSolvedOn = StreakToday.AddDays(-10),
            SevenDayRewardedAtUtc = best >= 7 ? seven : null,
            ThirtyDayRewardedAtUtc = best >= 30 ? seven.AddDays(23) : null
        };
        Assert.Equal(0, UserStreakService.GetCurrentStreak(streak, StreakToday));
        Assert.Equal(best, UserStreakService.GetBestStreak(streak));
        Assert.Equal(xp, UserStreakService.GetRewardXp(streak));
    }

    [Fact]
    public async Task Stored_streak_update_rejects_null_context()
    {
        await Assert.ThrowsAsync<ArgumentNullException>(() =>
            UserStreakService.UpdateAsync(null!, 1, DateTime.UtcNow, CancellationToken.None));
    }
}
