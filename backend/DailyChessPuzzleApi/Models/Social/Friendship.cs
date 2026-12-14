namespace DailyChessPuzzleApi.Models.Social;

public sealed class Friendship
{
    public int UserAId { get; set; }
    public int UserBId { get; set; }

    public DateTime CreatedAtUtc { get; set; }
}