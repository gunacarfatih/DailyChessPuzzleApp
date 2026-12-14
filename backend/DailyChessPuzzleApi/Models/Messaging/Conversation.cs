namespace DailyChessPuzzleApi.Models.Messaging;

public sealed class Conversation
{
    public Guid Id { get; set; }

    public int? UserAId { get; set; }

    public int? UserBId { get; set; }

    public ConversationStatus Status { get; set; }
        = ConversationStatus.Pending;

    public long LastMessageSequence { get; set; }

    public DateTime CreatedAtUtc { get; set; }

    public DateTime UpdatedAtUtc { get; set; }

    public DateTime? LastMessageAtUtc { get; set; }
}