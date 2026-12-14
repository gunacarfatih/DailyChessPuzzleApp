namespace DailyChessPuzzleApi.Models.Messaging;

public sealed class MessageRequest
{
    public Guid Id { get; set; }

    public Guid ConversationId { get; set; }

    public int? SenderId { get; set; }

    public int? RecipientId { get; set; }

    public MessageRequestStatus Status { get; set; }
        = MessageRequestStatus.Pending;

    public DateTime CreatedAtUtc { get; set; }

    public DateTime? RespondedAtUtc { get; set; }
}