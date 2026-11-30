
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
}
