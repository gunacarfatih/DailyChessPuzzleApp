namespace DailyChessPuzzleApi.Models.Social;

public sealed class FriendRequest
{
    public Guid Id { get; set; }

    public int SenderId { get; set; }
    public int RecipientId { get; set; }

    public int UserAId { get; set; }
    public int UserBId { get; set; }

    public FriendRequestStatus Status { get; set; }
        = FriendRequestStatus.Pending;

    public DateTime CreatedAtUtc { get; set; }
    public DateTime ExpiresAtUtc { get; set; }
    public DateTime? RespondedAtUtc { get; set; }
}