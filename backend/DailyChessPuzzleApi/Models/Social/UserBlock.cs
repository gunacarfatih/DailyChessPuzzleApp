namespace DailyChessPuzzleApi.Models.Social;

public sealed class UserBlock
{
    public int BlockerId { get; set; }
    public int BlockedUserId { get; set; }

    public DateTime CreatedAtUtc { get; set; }
}