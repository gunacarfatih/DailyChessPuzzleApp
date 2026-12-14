namespace DailyChessPuzzleApi.Models.Messaging;

public sealed class Message
{
    public Guid Id { get; set; }

    public Guid ConversationId { get; set; }

    public int? SenderId { get; set; }

    public Guid ClientMessageId { get; set; }

    public string OriginalContentFingerprint { get; set; }
        = string.Empty;

    public long Sequence { get; set; }

    public MessageType Type { get; set; }
        = MessageType.Text;

    public string? Content { get; set; }

    public string? SystemPayloadJson { get; set; }

    public DateTime CreatedAtUtc { get; set; }

    public DateTime? EditedAtUtc { get; set; }

    public DateTime? DeletedForEveryoneAtUtc { get; set; }

    public long Version { get; set; }
}