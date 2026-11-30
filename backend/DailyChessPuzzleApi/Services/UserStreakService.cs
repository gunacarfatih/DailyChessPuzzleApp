using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services;

public static class UserStreakService
{
    // Full recalculation for historical data and existing callers.
    public static Task<UserStreak> UpdateAsync(
        ApplicationDbContext db,
        int userId,
        DateTime completedAtUtc,
        CancellationToken ct)
    {
        return UpdateCoreAsync(
            db,
            userId,
            playedOn: null,
            completedAtUtc,
            ct);
    }

    // Incremental update for a newly persisted daily completion.
    public static Task<UserStreak> UpdateAsync(
        ApplicationDbContext db,
        int userId,
        DateOnly playedOn,
        DateTime completedAtUtc,
        CancellationToken ct)
    {
        return UpdateCoreAsync(
            db,
            userId,
            playedOn,
            completedAtUtc,
            ct);
    }

    private static async Task<UserStreak> UpdateCoreAsync(
        ApplicationDbContext db,
        int userId,
        DateOnly? playedOn,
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

        var streak = await db.UserStreaks
            .SingleOrDefaultAsync(
                x => x.UserId == userId,
                ct);

        var updatedIncrementally = false;

        if (streak is not null && playedOn.HasValue)
        {
            updatedIncrementally =
                await TryApplyIncrementalUpdateAsync(
                    db,
                    userId,
                    streak,
                    playedOn.Value,
                    today,
                    ct);
        }

        if (!updatedIncrementally)
        {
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

            if (streak is null)
            {
                streak = new UserStreak
                {
                    UserId = userId
                };

                db.UserStreaks.Add(streak);
            }

            streak.LastSolvedOn = result.LastSolvedOn;
            streak.CurrentStreak = result.LatestStreak;

            streak.BestStreak = Math.Max(
                streak.BestStreak,
                result.BestStreak);
        }

        var updatedStreak = streak
            ?? throw new InvalidOperationException(
                "Streak state could not be initialized.");

        ApplyMilestoneRewards(
            updatedStreak,
            completedAtUtc);

        updatedStreak.UpdatedAtUtc = DateTime.UtcNow;

        await db.SaveChangesAsync(ct);

        return updatedStreak;
    }

    private static async Task<bool> TryApplyIncrementalUpdateAsync(
        ApplicationDbContext db,
        int userId,
        UserStreak streak,
        DateOnly playedOn,
        DateOnly today,
        CancellationToken ct)
    {
        // Only today's completion is eligible for incremental updates.
        if (playedOn != today)
            return false;

        // Missing or inconsistent state requires recalculation.
        if (!streak.LastSolvedOn.HasValue ||
            streak.CurrentStreak <= 0 ||
            streak.BestStreak < streak.CurrentStreak)
        {
            return false;
        }

        var lastSolvedOn = streak.LastSolvedOn.Value;

        if (lastSolvedOn > today)
            return false;

        if (playedOn < lastSolvedOn)
            return false;

        var elapsedDays =
            playedOn.DayNumber -
            lastSolvedOn.DayNumber;

        // Reprocessing the same date must not increase the streak.
        if (elapsedDays == 0)
            return true;

        // Previously excluded future-dated records may now
        // fall between the stored streak and today's completion.
        if (elapsedDays > 1)
        {
            var hasUnprocessedDailyRecords =
                await db.ProfileProgress
                    .AsNoTracking()
                    .AnyAsync(
                        x =>
                            x.UserId == userId &&
                            x.Kind == "daily" &&
                            x.PlayedOn > lastSolvedOn &&
                            x.PlayedOn < playedOn,
                        ct);

            if (hasUnprocessedDailyRecords)
                return false;
        }

        streak.CurrentStreak = elapsedDays == 1
            ? checked(streak.CurrentStreak + 1)
            : 1;

        streak.LastSolvedOn = playedOn;

        streak.BestStreak = Math.Max(
            streak.BestStreak,
            streak.CurrentStreak);

        return true;
    }

    private static void ApplyMilestoneRewards(
        UserStreak streak,
        DateTime completedAtUtc)
    {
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