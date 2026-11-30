
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services;

public static class UserStreakService
{
    public static async Task<UserStreak> UpdateAsync(
        ApplicationDbContext db,
        int userId,
        DateTime completedAtUtc,
        CancellationToken ct)
    {
        ArgumentNullException.ThrowIfNull(db);
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(userId);

        if (completedAtUtc.Kind != DateTimeKind.Utc)
        {
            throw new ArgumentException(
                "Completion time must be UTC.",
                nameof(completedAtUtc));
        }

        if (db.Database.CurrentTransaction == null)
        {
            throw new InvalidOperationException(
                "Streak updates require an active transaction.");
        }

        // The caller must hold the user row lock.
        var today = DateOnly.FromDateTime(DateTime.UtcNow);

        var rows = await db.ProfileProgress
            .AsNoTracking()
            .Where(x =>
                x.UserId == userId &&
                x.Kind == "daily" &&
                x.PlayedOn <= today)
            .ToListAsync(ct);

        var result = StreakCalculator.Calculate(
            rows,
            today);

        var streak = await db.UserStreaks
            .SingleOrDefaultAsync(
                x => x.UserId == userId,
                ct);

        if (streak == null)
        {
            streak = new UserStreak
            {
                UserId = userId
            };

            db.UserStreaks.Add(streak);
        }

        streak.LastSolvedOn = result.LastSolvedOn;

        // Store the latest streak even if it has expired.
        // Its active value is calculated when reading.
        streak.CurrentStreak = result.LatestStreak;

        // Previously achieved records must be preserved.
        streak.BestStreak = Math.Max(
            streak.BestStreak,
            result.BestStreak);

        var rewardedAtUtc = completedAtUtc;

        if (streak.SevenDayRewardedAtUtc.HasValue &&
            rewardedAtUtc < streak.SevenDayRewardedAtUtc.Value)
        {
            rewardedAtUtc =
                streak.SevenDayRewardedAtUtc.Value;
        }

        if (streak.BestStreak >= 7 &&
            !streak.SevenDayRewardedAtUtc.HasValue)
        {
            streak.SevenDayRewardedAtUtc = rewardedAtUtc;
        }

        if (streak.BestStreak >= 30 &&
            !streak.ThirtyDayRewardedAtUtc.HasValue)
        {
            streak.ThirtyDayRewardedAtUtc = rewardedAtUtc;
        }

        streak.UpdatedAtUtc = DateTime.UtcNow;

        await db.SaveChangesAsync(ct);

        return streak;
    }

    public static int GetCurrentStreak(
        UserStreak? streak,
        DateOnly today)
    {
        if (streak == null ||
            !streak.LastSolvedOn.HasValue)
        {
            return 0;
        }

        var elapsedDays =
            today.DayNumber -
            streak.LastSolvedOn.Value.DayNumber;

        return elapsedDays is 0 or 1
            ? streak.CurrentStreak
            : 0;
    }

    public static int GetBestStreak(
        UserStreak? streak)
    {
        return streak?.BestStreak ?? 0;
    }

    public static int GetRewardXp(
        UserStreak? streak)
    {
        if (streak == null)
            return 0;

        return
            (streak.SevenDayRewardedAtUtc.HasValue
                ? 100
                : 0)
            +
            (streak.ThirtyDayRewardedAtUtc.HasValue
                ? 500
                : 0);
    }
}
