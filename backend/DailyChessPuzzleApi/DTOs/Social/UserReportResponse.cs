using DailyChessPuzzleApi.Models.Social;

namespace DailyChessPuzzleApi.DTOs.Social;

public sealed record UserReportResponse(
    Guid ReportId,
    UserReportStatus Status,
    DateTime CreatedAtUtc);