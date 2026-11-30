namespace DailyChessPuzzleApi.Models;

public sealed class UserStreak
{
    public int UserId { get; set; }

    public User User { get; set; } = null!;

    public int CurrentStreak { get; set; }

    public int BestStreak { get; set; }

    public DateOnly? LastSolvedOn { get; set; }

    public DateTime? SevenDayRewardedAtUtc { get; set; }

    public DateTime? ThirtyDayRewardedAtUtc { get; set; }

    public DateTime UpdatedAtUtc { get; set; }
}