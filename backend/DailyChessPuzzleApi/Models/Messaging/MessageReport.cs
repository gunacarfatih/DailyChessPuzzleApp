namespace DailyChessPuzzleApi.Models.Messaging;

public sealed class MessageReport
{
    public Guid Id { get; set; }

    public Guid MessageId { get; set; }

    public int? ReporterId { get; set; }

    public int? ReportedUserId { get; set; }

    public MessageReportReason Reason { get; set; }

    public MessageReportStatus Status { get; set; }
        = MessageReportStatus.Pending;

    public string? Description { get; set; }

    public DateTime CreatedAtUtc { get; set; }

    public DateTime? ResolvedAtUtc { get; set; }
}