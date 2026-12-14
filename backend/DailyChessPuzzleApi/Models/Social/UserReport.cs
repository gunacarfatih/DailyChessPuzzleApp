namespace DailyChessPuzzleApi.Models.Social;

public sealed class UserReport
{
    public Guid Id { get; set; }

    public int? ReporterId { get; set; }
    public int? ReportedUserId { get; set; }

    public UserReportReason Reason { get; set; }

    public string? Description { get; set; }

    public UserReportStatus Status { get; set; }
        = UserReportStatus.Pending;

    public DateTime CreatedAtUtc { get; set; }
    public DateTime? ResolvedAtUtc { get; set; }
}