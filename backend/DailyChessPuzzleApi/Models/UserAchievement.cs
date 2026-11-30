namespace DailyChessPuzzleApi.Models;

public sealed class UserAchievement
{
    public long Id { get; set; }

    public int UserId { get; set; }

    public User User { get; set; } = null!;

    public string AchievementId { get; set; } = string.Empty;

    public DateTime UnlockedAtUtc { get; set; }
}