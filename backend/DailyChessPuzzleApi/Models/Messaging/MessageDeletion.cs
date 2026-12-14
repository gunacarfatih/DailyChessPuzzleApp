namespace DailyChessPuzzleApi.Models.Messaging;

public sealed class MessageDeletion
{
    public Guid MessageId { get; set; }

    public int UserId { get; set; }

    public DateTime DeletedAtUtc { get; set; }
}