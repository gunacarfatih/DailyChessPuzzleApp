using System.Data;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services;

public static class ProfileProgression
{
    private sealed record Metrics(
        int Daily,
        int Bonus,
        int Perfect,
        int BestStreak,
        int Xp,
        int Hard,
        int NoHint,
        int NoWrong);

    private sealed record ProfileStatistics(
        int Daily,
        int Bonus,
        int Perfect,
        int BaseXp,
        int Hard,
        int NoHint,
        int NoWrong,
        double AverageSeconds,
        double AverageWrongMoves);

    private sealed record Achievement(
        string Id,
        string Title,
        string Description,
        Func<Metrics, int> Current,
        int Goal);

    private static readonly Achievement[] Catalog =
    {
        new("first_solve", "İlk Adım", "İlk bulmacanı çöz.", m => m.Daily + m.Bonus, 1),
        new("daily_10", "Alışkanlık", "10 günlük bulmaca çöz.", m => m.Daily, 10),
        new("daily_50", "Düzenli Oyuncu", "50 günlük bulmaca çöz.", m => m.Daily, 50),
        new("daily_100", "Yüzüncü Zafer", "100 günlük bulmaca çöz.", m => m.Daily, 100),
        new("daily_365", "Her Gün Tahta Başında", "365 günlük bulmaca çöz.", m => m.Daily, 365),

        new("streak_3", "Üç Günlük Seri", "3 günlük seri yap.", m => m.BestStreak, 3),
        new("streak_7", "Haftalık Seri", "7 günlük seri yap.", m => m.BestStreak, 7),
        new("streak_30", "Aylık Seri", "30 günlük seri yap.", m => m.BestStreak, 30),
        new("streak_100", "Demir Disiplin", "100 günlük seri yap.", m => m.BestStreak, 100),

        new("bonus_1", "Ekstra Tur", "İlk bonus bulmacanı çöz.", m => m.Bonus, 1),
        new("bonus_10", "Bonus Avcısı", "10 bonus bulmaca çöz.", m => m.Bonus, 10),
        new("bonus_50", "Bonus Ustası", "50 bonus bulmaca çöz.", m => m.Bonus, 50),

        new("perfect_1", "Temiz Çözüm", "Hata ve ipucu olmadan çöz.", m => m.Perfect, 1),
        new("perfect_10", "Keskin Görüş", "10 kusursuz çözüm yap.", m => m.Perfect, 10),
        new("perfect_50", "Hatasız Usta", "50 kusursuz çözüm yap.", m => m.Perfect, 50),

        new("solves_25", "Taktik Öğrencisi", "25 bulmaca çöz.", m => m.Daily + m.Bonus, 25),
        new("solves_250", "Taktik Uzmanı", "250 bulmaca çöz.", m => m.Daily + m.Bonus, 250),
        new("solves_1000", "Satranç Makinesi", "1000 bulmaca çöz.", m => m.Daily + m.Bonus, 1000),

        new("xp_500", "İlk Birikim", "500 XP kazan.", m => m.Xp, 500),
        new("xp_2500", "Tecrübe", "2500 XP kazan.", m => m.Xp, 2500),
        new("xp_10000", "Kıdemli", "10000 XP kazan.", m => m.Xp, 10000),
        new("xp_50000", "Efsane", "50000 XP kazan.", m => m.Xp, 50000),

        new("hard_1", "Zorlu Mücadele", "2001 ve üzeri rating bulmacayı çöz.", m => m.Hard, 1),
        new("hard_10", "Zorluk Tanımaz", "10 zor bulmaca çöz.", m => m.Hard, 10),
        new("hard_50", "Usta Taktikçi", "50 zor bulmaca çöz.", m => m.Hard, 50),

        new("no_hint_25", "Kendi Sezgine Güven", "25 bulmacayı ipucusuz çöz.", m => m.NoHint, 25),
        new("no_wrong_25", "Soğukkanlı", "25 bulmacayı hatasız çöz.", m => m.NoWrong, 25),

        new("mixed_10", "Çok Yönlü", "10 bonus ve 10 günlük bulmaca çöz.", m => Math.Min(m.Daily, m.Bonus), 10),

        new("streak_14", "İki Haftalık Seri", "14 günlük seri yap.", m => m.BestStreak, 14),
        new("streak_60", "Tahtanın Daimîsi", "60 günlük seri yap.", m => m.BestStreak, 60),
    };

    // ---------------------------------------------------------
    // XP
    // ---------------------------------------------------------

    public static int DifficultyBonus(int rating) =>
        PuzzleDifficulty.XpBonusFor(rating);

    public static int AwardXp(
        int difficultyBonus,
        int wrongMoves,
        bool usedHint) =>
        100 + difficultyBonus
        + (wrongMoves == 0 ? 25 : 0)
        + (!usedHint ? 25 : 0);

    // ---------------------------------------------------------
    // LEVEL
    // ---------------------------------------------------------

    public static long XpForLevel(int level)
    {
        if (level < 1)
            throw new ArgumentOutOfRangeException(nameof(level));

        return checked(25L * (level - 1L) * (level + 6L));
    }

    public static int LevelFor(int xp)
    {
        var totalXp = Math.Max(0, xp);

        var level = Math.Max(
            1,
            (int)Math.Floor(
                (Math.Sqrt(49d + 4d * totalXp / 25d) - 5d) / 2d));

        while (XpForLevel(level + 1) <= totalXp)
            level++;

        while (level > 1 && XpForLevel(level) > totalXp)
            level--;

        return level;
    }

    public static double LevelProgressFor(int xp)
    {
        var totalXp = Math.Max(0, xp);
        var level = LevelFor(totalXp);

        var currentThreshold = XpForLevel(level);
        var nextThreshold = XpForLevel(level + 1);

        return (totalXp - currentThreshold)
            / (double)(nextThreshold - currentThreshold);
    }

    // ---------------------------------------------------------
    // RANK
    // ---------------------------------------------------------

    public static string RankFor(int level) => level switch
    {
        >= 100 => "Legend",
        >= 75 => "Grandmaster",
        >= 50 => "Master",
        >= 40 => "Diamond",
        >= 30 => "Platinum",
        >= 20 => "Gold",
        >= 10 => "Silver",
        _ => "Bronze"
    };

    // ---------------------------------------------------------
    // SHARED PROFILE METRICS
    // ---------------------------------------------------------

    private static async Task<ProfileStatistics> LoadStatisticsAsync(
        ApplicationDbContext db,
        int userId,
        CancellationToken ct)
    {
        var statistics = await db.ProfileProgress
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .GroupBy(x => x.UserId)
            .Select(group => new ProfileStatistics(
                group.Count(x => x.Kind == "daily"),
                group.Count(x => x.Kind == "bonus"),
                group.Count(x => x.WrongMoves == 0 && !x.UsedHint),
                group.Sum(x => x.Xp),
                group.Count(x => x.DifficultyBonus == 50),
                group.Count(x => !x.UsedHint),
                group.Count(x => x.WrongMoves == 0),
                group.Average(x => (double)x.PuzzleAttempt.Seconds),
                group.Average(x => (double)x.WrongMoves)))
            .SingleOrDefaultAsync(ct);

        return statistics ?? new ProfileStatistics(
            0, 0, 0, 0, 0, 0, 0, 0, 0);
    }

    private static Metrics CalculateMetrics(
        ProfileStatistics statistics,
        UserStreak? streak)
    {
        return new Metrics(
            Daily: statistics.Daily,
            Bonus: statistics.Bonus,
            Perfect: statistics.Perfect,
            BestStreak: UserStreakService.GetBestStreak(streak),
            Xp: checked(statistics.BaseXp + UserStreakService.GetRewardXp(streak)),
            Hard: statistics.Hard,
            NoHint: statistics.NoHint,
            NoWrong: statistics.NoWrong);
    }

    // ---------------------------------------------------------
    // PROFILE XP AWARD
    // ---------------------------------------------------------

    public static async Task AwardAsync(
        ApplicationDbContext db,
        int userId,
        PuzzleAttempt attempt,
        string kind,
        int difficultyBonus,
        int wrongMoves,
        bool usedHint,
        CancellationToken ct)
    {
        // The caller must hold the user row lock
        // within the puzzle finalization transaction.
        if (db.Database.CurrentTransaction == null)
        {
            throw new InvalidOperationException(
                "Profile awards require an active transaction.");
        }

        if (userId <= 0 || attempt.UserId != userId)
        {
            throw new ArgumentException(
                "The puzzle attempt does not belong to the user.",
                nameof(userId));
        }

        if (attempt.Id <= 0)
        {
            throw new ArgumentException(
                "The puzzle attempt must be persisted first.",
                nameof(attempt));
        }

        if (kind is not ("daily" or "bonus"))
        {
            throw new ArgumentException(
                "Invalid profile progression kind.",
                nameof(kind));
        }

        if (attempt.IsScoreDepleted || attempt.Score <= 0m)
            return;

        var alreadyAwarded = await db.ProfileProgress
            .AsNoTracking()
            .AnyAsync(
                x => x.UserId == userId &&
                     x.PuzzleAttemptId == attempt.Id,
                ct);

        if (alreadyAwarded)
            return;

        db.ProfileProgress.Add(new ProfileProgress
        {
            UserId = userId,
            PuzzleAttemptId = attempt.Id,
            Kind = kind,
            Xp = AwardXp(difficultyBonus, wrongMoves, usedHint),
            DifficultyBonus = difficultyBonus,
            WrongMoves = wrongMoves,
            UsedHint = usedHint,
            PlayedOn = attempt.PlayedOn,
            CreatedAtUtc = attempt.SubmittedAtUtc
        });

        await db.SaveChangesAsync(ct);

        UserStreak? updatedStreak = null;

        if (kind == "daily")
        {
            updatedStreak = await UserStreakService.UpdateAsync(
                db,
                userId,
                attempt.PlayedOn,
                attempt.SubmittedAtUtc,
                ct);
        }

        await UnlockAchievementsAsync(
            db,
            userId,
            attempt.SubmittedAtUtc,
            updatedStreak,
            ct);
    }

    // ---------------------------------------------------------
    // ACHIEVEMENT UNLOCKING
    // ---------------------------------------------------------

    private static async Task UnlockAchievementsAsync(
        ApplicationDbContext db,
        int userId,
        DateTime unlockedAtUtc,
        UserStreak? updatedStreak,
        CancellationToken ct)
    {
        var existingIds = await db.UserAchievements
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .Select(x => x.AchievementId)
            .ToListAsync(ct);

        var unlockedIds = existingIds.ToHashSet(
            StringComparer.Ordinal);

        if (Catalog.All(a => unlockedIds.Contains(a.Id)))
            return;

        var statistics = await LoadStatisticsAsync(db, userId, ct);

        var streak = updatedStreak ?? await db.UserStreaks
            .AsNoTracking()
            .SingleOrDefaultAsync(x => x.UserId == userId, ct);

        var metrics = CalculateMetrics(statistics, streak);

        var newAchievements = Catalog
            .Where(a =>
                !unlockedIds.Contains(a.Id) &&
                a.Current(metrics) >= a.Goal)
            .Select(a => new UserAchievement
            {
                UserId = userId,
                AchievementId = a.Id,
                UnlockedAtUtc = unlockedAtUtc
            })
            .ToArray();

        if (newAchievements.Length == 0)
            return;

        db.UserAchievements.AddRange(newAchievements);

        await db.SaveChangesAsync(ct);
    }

    // ---------------------------------------------------------
    // PROFILE API
    // ---------------------------------------------------------

    public static async Task<object> GetAsync(
        ApplicationDbContext db,
        int userId,
        CancellationToken ct)
    {
        await using var transaction =
            await db.Database.BeginTransactionAsync(
                IsolationLevel.RepeatableRead, ct);

        var statistics = await LoadStatisticsAsync(db, userId, ct);

        var unlockedAchievements = await db.UserAchievements
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .ToDictionaryAsync(
                x => x.AchievementId,
                x => x.UnlockedAtUtc,
                ct);

        var streak = await db.UserStreaks
            .AsNoTracking()
            .SingleOrDefaultAsync(x => x.UserId == userId, ct);

        await transaction.CommitAsync(ct);

        var metrics = CalculateMetrics(statistics, streak);

        var today = DateOnly.FromDateTime(DateTime.UtcNow);

        var currentStreak = UserStreakService.GetCurrentStreak(
            streak,
            today);

        var xp = metrics.Xp;
        var level = LevelFor(xp);
        var solved = metrics.Daily + metrics.Bonus;

        var achievements = Catalog.Select(a =>
        {
            var value = a.Current(metrics);

            var unlocked = unlockedAchievements.TryGetValue(
                a.Id,
                out var unlockedAtUtc);

            return new
            {
                id = a.Id,
                title = a.Title,
                description = a.Description,
                unlocked,
                progress = unlocked
                    ? a.Goal
                    : Math.Clamp(value, 0, a.Goal),
                goal = a.Goal,
                unlockedAtUtc = unlocked
                    ? (DateTime?)unlockedAtUtc
                    : null
            };
        }).ToArray();

        return new
        {
            xp,
            level,
            rank = RankFor(level),

            currentStreak,
            bestStreak = metrics.BestStreak,

            solved,
            dailySolved = metrics.Daily,
            bonusSolved = metrics.Bonus,

            perfect = metrics.Perfect,
            noHint = metrics.NoHint,
            noWrong = metrics.NoWrong,
            hardSolved = metrics.Hard,

            averageSeconds = solved == 0
                ? 0
                : (int)Math.Round(
                    statistics.AverageSeconds),

            averageWrongMoves = solved == 0
                ? 0
                : Math.Round(
                    statistics.AverageWrongMoves, 1),

            levelProgress = LevelProgressFor(xp),

            achievements,
            achievementCount = Catalog.Length
        };
    }
}
