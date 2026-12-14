namespace DailyChessPuzzleApi.Models.Messaging;

public sealed class ConversationMember
{
    public Guid ConversationId { get; set; }

    public int UserId { get; set; }

    public long LastDeliveredSequence { get; set; }

    public long LastReadSequence { get; set; }

    public long HiddenThroughSequence { get; set; }

    public bool IsMuted { get; set; }

    public DateTime? MutedUntilUtc { get; set; }

    public DateTime JoinedAtUtc { get; set; }

    public DateTime UpdatedAtUtc { get; set; }
}